namespace Sample.Tests;

public sealed class GreetingTests
{
    [Fact]
    public void For_GreetsByName() => Assert.Equal("Hello, Ana!", Greeting.For("Ana"));
}