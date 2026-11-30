using System;
using System.Threading;
using UnityEngine;
using ValheimAdminMenu;

namespace Valheaven
{
    /// <summary>Native version.dll calls this from a worker thread after Mono is up.</summary>
    public static class Entrypoint
    {
        private static int scheduled;

        public static void Start()
        {
            if (Interlocked.Exchange(ref scheduled, 1) != 0) return;

            // Unity owns the main-thread queue. Patching its live startup callbacks from this thread can race scene loading.
            for (int attempt = 0; ; attempt++)
            {
                var mainThread = Awaitable.MainThreadAsync().GetAwaiter();
                if (mainThread.IsCompleted)
                {
                    InitializeOnMainThread();
                    return;
                }

                try
                {
                    mainThread.OnCompleted(InitializeOnMainThread);
                    return;
                }
                catch (NullReferenceException) when (attempt < 100)
                {
                    // Mono may be ready before Unity has set up its synchronization context.
                    Thread.Sleep(50);
                }
            }
        }

        private static async void InitializeOnMainThread()
        {
            var shutdown = Application.exitCancellationToken;
            int failures = 0;
            float retryAt = 0f;
            try
            {
                while (!shutdown.IsCancellationRequested)
                {
                    var database = ObjectDB.instance;
                    if (database && database.m_items != null && database.m_items.Count > 0 &&
                        Time.realtimeSinceStartup >= retryAt)
                    {
                        try
                        {
                            var host = new GameObject("ValheavenHost");
                            UnityEngine.Object.DontDestroyOnLoad(host);
                            host.AddComponent<Plugin>();
                            AppLog.Info("Bootstrap host created on main thread (" + SystemInfo.graphicsDeviceType + ").");
                            return;
                        }
                        catch (Exception ex)
                        {
                            failures++;
                            retryAt = Time.realtimeSinceStartup + 1f;
                            if (failures <= 5 || failures % 60 == 0)
                                AppLog.Error("Bootstrap failed (attempt " + failures + "): " + ex);
                        }
                    }

                    await Awaitable.NextFrameAsync(shutdown);
                }
            }
            catch (OperationCanceledException) when (shutdown.IsCancellationRequested) { }
            catch (Exception ex) { AppLog.Error("Bootstrap failed: " + ex); }
        }
    }
}
