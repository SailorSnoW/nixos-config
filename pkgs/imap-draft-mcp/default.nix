{
  lib,
  python3Packages,
}:
python3Packages.buildPythonApplication {
  pname = "imap-draft-mcp";
  version = "0.1.0";
  pyproject = true;

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./pyproject.toml
      ./imap_draft_mcp
      ./tests
    ];
  };

  build-system = [ python3Packages.setuptools ];

  dependencies = [ python3Packages.mcp ];

  nativeCheckInputs = [ python3Packages.pytestCheckHook ];

  pythonImportsCheck = [ "imap_draft_mcp" ];

  meta = {
    description = "Read-only + draft-only multi-account IMAP MCP server";
    license = lib.licenses.mit;
    mainProgram = "imap-draft-mcp";
  };
}
