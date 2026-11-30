// Export the UI and local profile functions identified in the supplied x64 build.
// @category DRG
import ghidra.app.decompiler.DecompInterface;
import ghidra.app.decompiler.DecompileResults;
import ghidra.app.script.GhidraScript;
import ghidra.program.model.listing.Function;
import ghidra.program.model.symbol.SourceType;
import java.nio.file.Files;
import java.nio.file.Path;

public class ExportMenu extends GhidraScript {
    private static final String SHA256 = "19e979974ab9a753ba6f04008e5d8de729dc740f8f477f9913573b37d7e26dc7";
    private static final long[] RVAS = {0xbe2c0, 0xba9a0, 0xb5fc0, 0x6a4d0, 0x71a80, 0x74340, 0x6a2c0};
    private static final String[] NAMES = {"MenuTabCatalog", "KeyDisplayName", "DrawSettings",
        "ListProfiles", "SaveSettings", "LoadSettings", "ProfilePath"};

    public void run() throws Exception {
        if (!SHA256.equalsIgnoreCase(currentProgram.getExecutableSHA256()) || getScriptArgs().length != 1)
            throw new IllegalArgumentException("Supply the documented DLL and one output directory.");
        Path output = Files.createDirectories(Path.of(getScriptArgs()[0]));
        Function[] functions = new Function[RVAS.length];
        for (int i = 0; i < RVAS.length; i++) {
            functions[i] = getFunctionAt(currentProgram.getImageBase().add(RVAS[i]));
            if (functions[i] == null) throw new IllegalStateException("Missing function " + NAMES[i]);
            functions[i].setName(NAMES[i], SourceType.USER_DEFINED);
        }
        DecompInterface decompiler = new DecompInterface();
        try {
            if (!decompiler.openProgram(currentProgram)) throw new IllegalStateException(decompiler.getLastMessage());
            for (Function function : functions) {
                DecompileResults result = decompiler.decompileFunction(function, 120, monitor);
                if (!result.decompileCompleted()) throw new IllegalStateException(result.getErrorMessage());
                Files.writeString(output.resolve(function.getName() + ".c"), result.getDecompiledFunction().getC());
                println("Exported " + function.getName());
            }
        } finally {
            decompiler.dispose();
        }
    }
}
