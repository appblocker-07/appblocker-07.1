using System;
using System.IO;

namespace FocusGuardBlocker;

/// <summary>
/// Where the helper and the Flutter app exchange their JSON files.
///
/// The three files are the whole protocol, so there is no port to open, no
/// socket to reconnect and nothing to firewall:
///
///   state.json      Flutter  -> helper   (enabled, blocked exes, unlock time)
///   events.log      helper   -> Flutter  (one JSON object per blocked app)
///   heartbeat.json  helper   -> Flutter  (pid, elevation, last foreground)
/// </summary>
internal sealed class BlockerPaths
{
    private BlockerPaths(string folder)
    {
        Folder = folder;
    }

    internal string Folder { get; }

    internal string StateFile => Path.Combine(Folder, "state.json");

    internal string EventsFile => Path.Combine(Folder, "events.log");

    internal string HeartbeatFile => Path.Combine(Folder, "heartbeat.json");

    internal static BlockerPaths ForCurrentUser()
    {
        string root = Environment.GetFolderPath(
            Environment.SpecialFolder.LocalApplicationData);
        if (string.IsNullOrEmpty(root))
        {
            root = Path.GetTempPath();
        }
        return new BlockerPaths(Path.Combine(root, "FocusGuard", "blocker"));
    }

    internal void EnsureExists()
    {
        Directory.CreateDirectory(Folder);
    }
}
