using System;
using System.Diagnostics;

namespace FocusGuardBlocker;

/// <summary>
/// The Windows Run key entry that brings the helper back at login:
/// <c>HKCU\Software\Microsoft\Windows\CurrentVersion\Run</c>, value
/// <c>FocusGuardBlocker</c>.
/// </summary>
/// <remarks>
/// <c>reg.exe</c> is used on purpose: it needs no extra package and behaves
/// the same on every Windows build, unlike P/Invoke into advapi32.
/// HKCU means no elevation is required to register the helper.
/// </remarks>
internal static class AutoStart
{
    internal const string RunKey =
        @"HKCU\Software\Microsoft\Windows\CurrentVersion\Run";

    internal const string ValueName = "FocusGuardBlocker";

    /// <summary>Registers the running helper executable.</summary>
    internal static bool Install()
    {
        string? exe = Environment.ProcessPath;
        if (string.IsNullOrEmpty(exe))
        {
            return false;
        }
        return RunReg(
            "add",
            RunKey,
            "/v",
            ValueName,
            "/t",
            "REG_SZ",
            "/d",
            "\"" + exe + "\"",
            "/f");
    }

    /// <summary>Removes the Run key entry.</summary>
    internal static bool Remove()
    {
        return RunReg("delete", RunKey, "/v", ValueName, "/f");
    }

    private static bool RunReg(params string[] arguments)
    {
        ProcessStartInfo info = new ProcessStartInfo("reg.exe")
        {
            CreateNoWindow = true,
            UseShellExecute = false,
        };
        foreach (string argument in arguments)
        {
            info.ArgumentList.Add(argument);
        }
        try
        {
            using Process? process = Process.Start(info);
            if (process == null)
            {
                return false;
            }
            process.WaitForExit();
            return process.ExitCode == 0;
        }
        catch (Exception)
        {
            return false;
        }
    }
}
