using System;
using System.Collections.Generic;
using System.IO;
using System.Text.Json;
using System.Text.Json.Serialization;

namespace FocusGuardBlocker;

/// <summary>The payload Flutter writes: is a session running, and what to hold back.</summary>
internal sealed class BlockerState
{
    [JsonPropertyName("enabled")]
    public bool Enabled { get; set; }

    [JsonPropertyName("blocked")]
    public List<string>? Blocked { get; set; }

    [JsonPropertyName("emergencyUnlockUntil")]
    public long EmergencyUnlockUntil { get; set; }

    [JsonPropertyName("flutterPid")]
    public int FlutterPid { get; set; }

    [JsonPropertyName("updatedAt")]
    public long UpdatedAt { get; set; }

    /// <summary>True while Focus Mode is on and no emergency window is open.</summary>
    internal bool ShouldBlock(long nowMs)
    {
        return Enabled && EmergencyUnlockUntil <= nowMs;
    }

    /// <summary>Case-insensitive match against the exe names Flutter sent.</summary>
    internal bool IsBlocked(string executable)
    {
        List<string>? blocked = Blocked;
        if (blocked == null)
        {
            return false;
        }
        foreach (string candidate in blocked)
        {
            if (string.Equals(
                candidate,
                executable,
                StringComparison.OrdinalIgnoreCase))
            {
                return true;
            }
        }
        return false;
    }
}

/// <summary>One line of <c>events.log</c>, read by the Flutter overlay.</summary>
internal sealed class BlockEventRecord
{
    [JsonPropertyName("type")]
    public string Type { get; set; } = "blocked";

    [JsonPropertyName("exe")]
    public string Executable { get; set; } = string.Empty;

    [JsonPropertyName("pid")]
    public int ProcessId { get; set; }

    [JsonPropertyName("at")]
    public long At { get; set; }
}

/// <summary>What <c>heartbeat.json</c> carries, so Flutter can show real status.</summary>
internal sealed class HeartbeatRecord
{
    [JsonPropertyName("pid")]
    public int ProcessId { get; set; }

    [JsonPropertyName("elevated")]
    public bool Elevated { get; set; }

    [JsonPropertyName("startedAt")]
    public long StartedAt { get; set; }

    [JsonPropertyName("aliveAt")]
    public long AliveAt { get; set; }

    [JsonPropertyName("foreground")]
    public string? Foreground { get; set; }

    [JsonPropertyName("version")]
    public int Version { get; set; } = 1;
}

/// <summary>
/// Tiny JSON helpers. Every failure is swallowed on purpose: a half-written
/// heartbeat or a locked file must never take the helper down.
/// </summary>
internal static class BlockerJson
{
    private static readonly JsonSerializerOptions Options = new JsonSerializerOptions
    {
        PropertyNameCaseInsensitive = true,
        WriteIndented = false,
    };

    internal static T? Read<T>(string path)
        where T : class
    {
        try
        {
            if (!File.Exists(path))
            {
                return null;
            }
            string text = File.ReadAllText(path);
            if (string.IsNullOrWhiteSpace(text))
            {
                return null;
            }
            return JsonSerializer.Deserialize<T>(text, Options);
        }
        catch (IOException)
        {
            return null;
        }
        catch (JsonException)
        {
            return null;
        }
        catch (UnauthorizedAccessException)
        {
            return null;
        }
    }

    internal static void WriteAtomic<T>(string path, T value)
    {
        try
        {
            string temp = path + ".tmp";
            File.WriteAllText(temp, JsonSerializer.Serialize(value, Options));
            File.Move(temp, path, overwrite: true);
        }
        catch (IOException)
        {
        }
        catch (UnauthorizedAccessException)
        {
        }
    }

    internal static void AppendLine<T>(string path, T value)
    {
        try
        {
            string line = JsonSerializer.Serialize(value, Options);
            using StreamWriter writer = new StreamWriter(path, append: true);
            writer.WriteLine(line);
        }
        catch (IOException)
        {
        }
        catch (UnauthorizedAccessException)
        {
        }
    }
}
