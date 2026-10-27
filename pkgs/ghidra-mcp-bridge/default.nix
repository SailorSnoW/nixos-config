{
  lib,
  python3Packages,
  fetchurl,
}:

let
  mcp_1 = python3Packages.buildPythonPackage rec {
    pname = "mcp";
    version = "1.29.0";
    format = "wheel";

    src = fetchurl {
      url = "https://files.pythonhosted.org/packages/py3/m/mcp/mcp-${version}-py3-none-any.whl";
      hash = "sha256-9aB1u2EfI9b00IDGoWmfpidy7rxWK6nmazBt3eHHVfc=";
    };

    dependencies =
      with python3Packages;
      [
        anyio
        httpx
        httpx-sse
        jsonschema
        pydantic
        pydantic-settings
        pyjwt
        python-multipart
        sse-starlette
        starlette
        typing-extensions
        typing-inspection
        uvicorn
      ]
      ++ pyjwt.optional-dependencies.crypto;

    pythonImportsCheck = [ "mcp" ];
  };
in

python3Packages.buildPythonApplication rec {
  pname = "ghidra-mcp-bridge";
  version = "7.0.0";
  format = "wheel";

  src = fetchurl {
    url = "https://github.com/bethington/ghidra-mcp/releases/download/v${version}/ghidra_mcp_bridge-${version}-py3-none-any.whl";
    hash = "sha256-p1BQBh0NFRTUsR5iiOp1dcCathJaE5TDP+NJ+3ZYu64=";
  };

  dependencies = [
    mcp_1
    python3Packages.pydantic
  ];

  pythonImportsCheck = [ "bridge_mcp_ghidra" ];

  meta = {
    description = "MCP bridge for the GhidraMCP Ghidra extension";
    homepage = "https://github.com/bethington/ghidra-mcp";
    license = lib.licenses.asl20;
    mainProgram = "bridge-mcp-ghidra";
  };
}
