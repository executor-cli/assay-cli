import Testing
@testable import AssayCLI

@Test
func rootCommandExposesNameAndVersion() {
    let configuration = AssayCLI.configuration

    #expect(configuration.commandName == "assay")
    #expect(configuration.version == appVersion)
}

@Test
func rootCommandRegistersFeatureSubcommands() {
    let subcommandNames = AssayCLI.configuration.subcommands.compactMap { $0.configuration.commandName }

    #expect(subcommandNames.contains("format"))
    #expect(subcommandNames.contains("linter"))
}
