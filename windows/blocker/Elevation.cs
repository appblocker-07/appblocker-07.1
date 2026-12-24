using System;
using System.Runtime.InteropServices;

namespace FocusGuardBlocker;

/// <summary>
/// Whether the helper is running with an elevated token.
///
/// P/Invoke rather than <c>WindowsPrincipal</c> so the project needs no extra
/// assembly reference: OpenProcessToken plus GetTokenInformation with
/// TokenElevation is the same answer the UAC prompt acts on.
/// </summary>
internal static class Elevation
{
    private const uint TokenQuery = 0x0008;
    private const int TokenElevationClass = 20;

    [DllImport("advapi32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool OpenProcessToken(
        IntPtr processHandle,
        uint desiredAccess,
        out IntPtr tokenHandle);

    [DllImport("advapi32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool GetTokenInformation(
        IntPtr tokenHandle,
        int informationClass,
        out uint information,
        uint informationLength,
        out uint returnLength);

    [DllImport("kernel32.dll")]
    private static extern IntPtr GetCurrentProcess();

    [DllImport("kernel32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool CloseHandle(IntPtr handle);

    internal static bool IsElevated()
    {
        if (!OpenProcessToken(GetCurrentProcess(), TokenQuery, out IntPtr token))
        {
            return false;
        }
        try
        {
            if (!GetTokenInformation(
                token,
                TokenElevationClass,
                out uint elevated,
                sizeof(uint),
                out uint _))
            {
                return false;
            }
            return elevated != 0;
        }
        finally
        {
            _ = CloseHandle(token);
        }
    }
}
