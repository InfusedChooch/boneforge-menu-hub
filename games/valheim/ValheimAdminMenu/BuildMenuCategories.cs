using System;
using System.Collections.Generic;
using System.Linq;
using HarmonyLib;

namespace ValheimAdminMenu
{
    /// <summary>
    /// The build menu's Categories tab lists only the game's own Piece.m_usage tags. This adds our hammer and cultivator
    /// categories after them; the game still handles scrolling, search and the piece buttons.
    /// </summary>
    internal static class BuildMenuCategories
    {
        // Clear of the game's tag ids (0 and up) and its special ones (-1 Show All, -10 new favorites category).
        internal const int FirstId = 10000;
        private static readonly List<string> names = new List<string>();

        internal static bool IsOurs(int tagId) => tagId >= FirstId && tagId - FirstId < names.Count;
        internal static string Name(int tagId) => names[tagId - FirstId];

        /// <summary>Adds an id for each category that has pieces. An id keeps its meaning all session, so a selected one stays right.</summary>
        internal static void AddTags(IEnumerable<KeyValuePair<string, Piece.PieceCategory>> source, ICollection<Piece.PieceCategory> available, List<int> tags)
        {
            var visible = source.Where(category => available.Contains(category.Value))
                .Select(category => category.Key).Distinct(StringComparer.Ordinal);
            foreach (string name in visible)
            {
                int index = names.IndexOf(name);
                if (index < 0) { index = names.Count; names.Add(name); }
                tags.Add(FirstId + index);
            }
        }

        internal static HashSet<Piece.PieceCategory> Members(int tagId, IEnumerable<KeyValuePair<string, Piece.PieceCategory>> source)
        {
            string name = Name(tagId);
            return new HashSet<Piece.PieceCategory>(source.Where(category => category.Key == name).Select(category => category.Value));
        }

        internal static IEnumerable<KeyValuePair<string, Piece.PieceCategory>> SourceFor(PieceTable table) =>
            CreativeHammer.IsOurTable(table) ? CreativeHammer.MenuCategories
            : PlantEverything.IsOurTable(table) ? PlantEverything.MenuCategories
            : Enumerable.Empty<KeyValuePair<string, Piece.PieceCategory>>();
    }

    [HarmonyPatch(typeof(ByUsagePieceList), nameof(ByUsagePieceList.UpdateAvailableTags))]
    internal static class BuildMenuTagsPatch
    {
        private static void Postfix(PieceTable pieceTable, List<int> ___m_availableTags)
        {
            if (!pieceTable) return;
            try
            {
                var available = new HashSet<Piece.PieceCategory>();
                foreach (var piece in pieceTable.m_availablePieces) if (piece) available.Add(piece.m_category);
                BuildMenuCategories.AddTags(BuildMenuCategories.SourceFor(pieceTable), available, ___m_availableTags);
            }
            catch (Exception caught) { AppLog.Swallow(caught); }
        }
    }

    // The game looks these up in an array of its own tag names, which would be out of range for our ids.
    [HarmonyPatch(typeof(ByUsagePieceList), nameof(ByUsagePieceList.GetTagDisplayName))]
    internal static class BuildMenuTagNamePatch
    {
        private static bool Prefix(int index, List<int> ___m_availableTags, ref string __result)
        {
            if (index < 0 || index >= ___m_availableTags.Count || !BuildMenuCategories.IsOurs(___m_availableTags[index])) return true;
            __result = BuildMenuCategories.Name(___m_availableTags[index]);
            return false;
        }
    }

    [HarmonyPatch(typeof(ByUsagePieceList), nameof(ByUsagePieceList.GetAvailablePiecesWithTag))]
    internal static class BuildMenuPiecesPatch
    {
        private static bool Prefix(int tagId, PieceTable pieceTable, IList<Piece> resultOut)
        {
            if (!BuildMenuCategories.IsOurs(tagId)) return true;
            // A different build list may have refreshed its tags since this list was opened.
            var members = BuildMenuCategories.Members(tagId, BuildMenuCategories.SourceFor(pieceTable));
            // Repair and remove go in every category, like the game's own.
            foreach (var piece in pieceTable.m_availablePieces)
                if (piece && (piece.m_repairPiece || piece.m_removePiece || members.Contains(piece.m_category)))
                    resultOut.Add(piece);
            return false;
        }
    }
}
