namespace Sample;

/// <summary>Builds greetings.</summary>
public static class Greeting
{
    /// <summary>Returns a greeting for <paramref name="name" />.</summary>
    public static string For(string name) => $"Hello, {name}!";
}