using UnityEngine;

namespace ValheimAdminMenu
{
    internal static class SculptCameraMotion
    {
        internal const float FlightSeconds = 1.2f;
        private const float PanResponse = 12f;
        private const float ZoomResponse = 18f;

        internal static Vector3 PanStep(ref Vector3 velocity, Vector3 desired, float seconds)
        {
            var difference = velocity - desired;
            float decay = Mathf.Exp(-PanResponse * seconds);
            velocity = desired + difference * decay;
            // Integrate the eased velocity across the frame so frame rate does not change the travel.
            return desired * seconds + difference * ((1f - decay) / PanResponse);
        }

        internal static float ZoomStep(float current, float target, float seconds)
        {
            float result = target + (current - target) * Mathf.Exp(-ZoomResponse * seconds);
            return Mathf.Abs(result - target) < .005f ? target : result;
        }

        internal static float FlightBlend(float seconds)
        {
            float t = Mathf.Clamp01(seconds / FlightSeconds);
            return t * t * t * (t * (t * 6f - 15f) + 10f);
        }

        internal static float HeightScale(float normalFov, float editorFov) =>
            Mathf.Tan(normalFov * Mathf.Deg2Rad / 2f) / Mathf.Tan(editorFov * Mathf.Deg2Rad / 2f);
    }

    internal sealed partial class TerrainSculptMode
    {
        private readonly struct CameraPose
        {
            private readonly Vector3 position;
            private readonly Quaternion rotation;
            internal readonly float Fov;

            internal CameraPose(Vector3 position, Quaternion rotation, float fov)
            {
                this.position = position;
                this.rotation = rotation;
                Fov = fov;
            }

            internal CameraPose(Camera camera) : this(camera.transform.position, camera.transform.rotation, camera.fieldOfView) { }

            internal void Apply(Camera camera)
            {
                camera.transform.SetPositionAndRotation(position, rotation);
                camera.fieldOfView = Fov;
            }

            internal CameraPose BlendTo(CameraPose target, float t) => new CameraPose(
                Vector3.Lerp(position, target.position, t), Quaternion.Slerp(rotation, target.rotation, t),
                Mathf.Lerp(Fov, target.Fov, t));
        }

        private CameraPose normalPose, shownPose, flightFrom;
        private bool hasNormalPose, returningToPlayer;
        private float flightElapsed = SculptCameraMotion.FlightSeconds;
        private float editorFov, cameraHeightScale = 1f, zoomTarget;
        private Vector3 panVelocity;

        internal bool OwnsCamera => Active || returningToPlayer;

        private void BeginEditorFlight()
        {
            flightFrom = hasNormalPose ? shownPose : new CameraPose(camera);
            float normalFov = hasNormalPose ? normalPose.Fov : flightFrom.Fov;
            editorFov = camera.orthographic ? normalFov : Mathf.Min(normalFov, 45f);
            // A narrower lens should keep the same terrain footprint at the same zoom setting.
            cameraHeightScale = camera.orthographic ? 1f : SculptCameraMotion.HeightScale(normalFov, editorFov);
            zoomTarget = altitude;
            panVelocity = Vector3.zero;
            returningToPlayer = false;
            flightElapsed = 0f;
        }

        private CameraPose EditorPose() => new CameraPose(focus + Vector3.up * (altitude * cameraHeightScale),
            Heading * Quaternion.Euler(90f, 0f, 0f), editorFov);

        private void ShowCameraPose(CameraPose pose)
        {
            shownPose = pose;
            hasNormalPose = true;
            pose.Apply(camera);
        }

        internal void RestoreCamera()
        {
            if (!hasNormalPose) return;
            hasNormalPose = false;
            if (camera) normalPose.Apply(camera);
        }

        private void ReleaseCamera()
        {
            RestoreCamera();
            returningToPlayer = false;
            camera = null;
            player = null;
            if (GameCamera.instance) GameCamera.instance.UpdateMouseCapture();
        }

        private void UpdatePan(Vector2 direction, float seconds)
        {
            var desired = Heading * (new Vector3(direction.x, 0f, direction.y).normalized * altitude);
            Vector3 step = SculptCameraMotion.PanStep(ref panVelocity, desired, seconds);
            if (step.sqrMagnitude > .00000001f) MoveFocus(step);
        }

        private void ChangeZoom(float wheel) => zoomTarget = Mathf.Clamp(zoomTarget * Mathf.Pow(.85f, wheel), 12f, 100f);
    }
}
