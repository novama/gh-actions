# Sample .NET library

The smallest repository that follows the `dotnet-conventions` skill: one package, one test
project, MinVer with a tag prefix per package, and lock files. The CI of this repository runs
`dotnet-build` and `nuget-release` (dry run) against it. It is never published.