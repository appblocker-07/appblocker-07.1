using System;
using System.IO;
using System.Threading;

namespace FocusGuardBlocker;

/// <summary>
/// Entry point of the background helper.
///
/// Started by the Flutter app, by the Run key at login, or by hand:
///
///   FocusGuardBlocker.exe                     watch the foreground window
///   FocusGuardBlocker.exe --install-autostart add the Run key entry
///   FocusGuardBlocker.exe --remove-autostart  remove the Run key entry
///   FocusGuardBlocker.exe --status            exit 0 when a helper is up
/// </summary>
internal static class Program
{
    private const string MutexName = @"Local\FocusGuardBlocker";
    private const int TickMs = 1000;

    private static int Main(string[] args)
    {
        if (Array.IndexOf(args, "--install-autostart") >= 0)
        {
            return AutoStart.Install() ? 0 : 1;
        }
        if (Array.IndexOf(args, "--remove-autostart") >= 0)
        {
            return AutoStart.Remove() ? 0 : 1;
        }
        if (Array.IndexOf(args, "--status") >= 0)
        {
            BlockerPaths paths = BlockerPaths.ForCurrentUser();
            return File.Exists(paths.HeartbeatFile) ? 0 : 1;
        }
        return Run();
    }

    /// <summary>
    /// The loop itself. One named mutex keeps a second copy from starting, so
    /// the Run key, the Flutter app and a manual launch all converge on a
    /// single watcher.
    /// </summary>
    private static int Run()
    {
        using Mutex mutex = new Mutex(
            initiallyOwned: true,
            MutexName,
            out bool created);
        if (!created)
        {
            return 0;
        }

        BlockerPaths paths = BlockerPaths.ForCurrentUser();
        paths.EnsureExists();

        ForegroundWatcher watcher = new ForegroundWatcher(paths);
        HeartbeatRecord beat = new HeartbeatRecord
        {
            ProcessId = Environment.ProcessId,
            Elevated = Elevation.IsElevated(),
            StartedAt = NowMs(),
        };

        while (true)
        {
            long startedAt = NowMs();
            try
            {
                watcher.Tick();
            }
            catch (Exception)
            {
                // A transient Win32 or process failure must not end the loop.
            }

            beat.Foreground = watcher.Foreground;
            beat.AliveAt = NowMs();
            BlockerJson.WriteAtomic(paths.HeartbeatFile, beat);

            int elapsed = (int)(NowMs() - startedAt);
            int wait = TickMs - elapsed;
            if (wait > 0)
            {
                Thread.Sleep(wait);
            }
        }
    }

    private static long NowMs()
    {
        return DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();
    }
}
