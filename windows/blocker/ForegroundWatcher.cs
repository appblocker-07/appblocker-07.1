using System;
using System.Diagnostics;
using System.IO;

namespace FocusGuardBlocker;

/// <summary>
/// The one-second loop: read the state Flutter wrote, look at the window in
/// front, and minimise it when it belongs to a blocked executable.
/// </summary>
/// <remarks>
/// Nothing is read from the screen or from the app's memory — only the
/// executable name behind the foreground window, which is what
/// <see cref="Win32.GetForegroundWindow"/> plus
/// <see cref="Win32.GetWindowThreadProcessId"/> give away.
/// </remarks>
internal sealed class ForegroundWatcher
{
    private const int DebounceMs = 1500;
    private const long MaxEventLogBytes = 256 * 1024;

    private readonly BlockerPaths _paths;
    private readonly int _ownPid = Environment.ProcessId;
    private readonly string _ownExe;

    private BlockerState _state = new BlockerState();
    private string? _lastBlocked;
    private long _lastBlockedAt;
    private bool _topmost;

    internal ForegroundWatcher(BlockerPaths paths)
    {
        _paths = paths;
        _ownExe = OwnExecutable();
    }

    /// <summary>The exe in front as of the last tick, for the heartbeat.</summary>
    internal string? Foreground { get; private set; }

    /// <summary>One pass of the loop.</summary>
    internal void Tick()
    {
        ReloadState();
        long now = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();

        ForegroundWindow? front = ReadForeground();
        Foreground = front?.Executable;

        if (!_state.ShouldBlock(now))
        {
            ReleaseTopmost();
            return;
        }
        if (front == null)
        {
            return;
        }
        ForegroundWindow window = front.GetValueOrDefault();
        if (!IsTarget(window))
        {
            return;
        }
        Block(window, now);
    }

    private void ReloadState()
    {
        BlockerState? next = BlockerJson.Read<BlockerState>(_paths.StateFile);
        if (next == null)
        {
            // Keep the previous payload: Flutter may be mid-write.
            return;
        }
        _state = next;
    }

    private bool IsTarget(ForegroundWindow window)
    {
        if (window.ProcessId == _ownPid)
        {
            return false;
        }
        if (window.ProcessId == _state.FlutterPid)
        {
            return false;
        }
        if (string.Equals(window.Executable, _ownExe, StringComparison.OrdinalIgnoreCase))
        {
            return false;
        }
        return _state.IsBlocked(window.Executable);
    }

    private void Block(ForegroundWindow window, long now)
    {
        if (window.Executable == _lastBlocked && now - _lastBlockedAt < DebounceMs)
        {
            return;
        }
        _lastBlocked = window.Executable;
        _lastBlockedAt = now;

        // Ask the window to go away first; Windows picks the next window.
        _ = Win32.ShowWindow(window.Handle, Win32.SwMinimize);

        BlockerJson.AppendLine(
            _paths.EventsFile,
            new BlockEventRecord
            {
                Executable = window.Executable,
                ProcessId = window.ProcessId,
                At = now,
            });

        // The Flutter window paints the glass wall, so bring it forward.
        RaiseFlutterWindow();
        TrimEventLog();
    }

    private void RaiseFlutterWindow()
    {
        int pid = _state.FlutterPid;
        if (pid <= 0)
        {
            return;
        }
        IntPtr window = FindVisibleWindow(pid);
        if (window == IntPtr.Zero)
        {
            return;
        }
        if (Win32.IsIconic(window))
        {
            _ = Win32.ShowWindow(window, Win32.SwRestore);
        }
        _ = Win32.SetWindowPos(
            window,
            Win32.HwndTopmost,
            0,
            0,
            0,
            0,
            Win32.SwpNoMove | Win32.SwpNoSize | Win32.SwpShowWindow);
        _ = Win32.BringWindowToTop(window);
        _ = Win32.SetForegroundWindow(window);
        _topmost = true;
    }

    private void ReleaseTopmost()
    {
        _lastBlocked = null;
        _lastBlockedAt = 0;
        if (!_topmost)
        {
            return;
        }
        IntPtr window = FindVisibleWindow(_state.FlutterPid);
        if (window != IntPtr.Zero)
        {
            _ = Win32.SetWindowPos(
                window,
                Win32.HwndNotTopmost,
                0,
                0,
                0,
                0,
                Win32.SwpNoMove | Win32.SwpNoSize);
        }
        _topmost = false;
    }

    private static IntPtr FindVisibleWindow(int pid)
    {
        if (pid <= 0)
        {
            return IntPtr.Zero;
        }
        IntPtr found = IntPtr.Zero;
        Win32.EnumWindows(
            (IntPtr handle, IntPtr state) =>
            {
                _ = state;
                _ = Win32.GetWindowThreadProcessId(handle, out uint owner);
                if (owner != (uint)pid)
                {
                    return true;
                }
                if (!Win32.IsWindowVisible(handle))
                {
                    return true;
                }
                if (Win32.GetWindowTextLength(handle) == 0)
                {
                    return true;
                }
                found = handle;
                return false;
            },
            IntPtr.Zero);
        return found;
    }

    private static ForegroundWindow? ReadForeground()
    {
        IntPtr handle = Win32.GetForegroundWindow();
        if (handle == IntPtr.Zero)
        {
            return null;
        }
        _ = Win32.GetWindowThreadProcessId(handle, out uint processId);
        if (processId == 0)
        {
            return null;
        }

        string? executable = ExecutableFor((int)processId);
        if (executable == null)
        {
            return null;
        }
        return new ForegroundWindow(handle, (int)processId, executable);
    }

    private static string? ExecutableFor(int pid)
    {
        try
        {
            // ProcessName stays readable for elevated processes, where
            // MainModule would throw an access denied.
            using Process process = Process.GetProcessById(pid);
            string name = process.ProcessName;
            if (name.EndsWith(".exe", StringComparison.OrdinalIgnoreCase))
            {
                return name;
            }
            return name + ".exe";
        }
        catch (ArgumentException)
        {
            return null;
        }
        catch (InvalidOperationException)
        {
            return null;
        }
    }

    private static string OwnExecutable()
    {
        string? path = Environment.ProcessPath;
        return string.IsNullOrEmpty(path) ? string.Empty : Path.GetFileName(path);
    }

    private void TrimEventLog()
    {
        try
        {
            FileInfo info = new FileInfo(_paths.EventsFile);
            if (info.Exists && info.Length > MaxEventLogBytes)
            {
                // Flutter notices the smaller file and starts from the top.
                info.Delete();
            }
        }
        catch (IOException)
        {
        }
        catch (UnauthorizedAccessException)
        {
        }
    }

    /// <summary>A foreground window and the exe that owns it.</summary>
    private readonly record struct ForegroundWindow(
        IntPtr Handle,
        int ProcessId,
        string Executable);
}
