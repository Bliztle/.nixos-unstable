{
  config,
  pkgs,
  stablePkgs,
  ...
}:
let
  fgaGrammar = pkgs.tree-sitter.buildGrammar {
    language = "fga";
    version = "0.1.0";
    src = pkgs.fetchFromGitHub {
      owner = "matoous";
      repo = "tree-sitter-fga";
      rev = "ce72d1c484ba133a18e966d67be66bce85695451";
      hash = "sha256-8op8IFKh3dZY02Yiehvqz1XyeOw9qSoe0f31M4yzw1U=";
    };
  };
in
{
  # VerifyPN uses a named CMake build directory, which clangd won't discover
  # automatically. Keep this local preference out of the project's source tree.
  xdg.configFile."clangd/config.yaml".text = builtins.toJSON {
    If.PathMatch = "${pkgs.lib.escapeRegex config.home.homeDirectory}/projects/verifypn/.*";
    CompileFlags.CompilationDatabase = "${config.home.homeDirectory}/projects/verifypn/build-release";
  };

  programs.nixvim = {
    # Include HLint suggestions (INFO/HINT), not just compiler errors.
    diagnostic.settings = {
      virtual_text = { source = "if_many"; };
      severity_sort = true;
      float.source = "if_many";
    };
    filetype.extension = {
      fga = "fga";
      openfga = "fga";
    };
    autoCmd = [
      {
        event = "FileType";
        desc = "Show inlay hints only in Haskell and Lean buffers";
        callback.__raw = ''
          function(args)
            local ft = args.match
            local enabled = ft == "haskell" or ft == "lhaskell" or ft == "lean"
            vim.lsp.inlay_hint.enable(enabled, { bufnr = args.buf })
          end
        '';
      }
      {
        event = "FileType";
        pattern = "fga";
        callback.__raw = "function(args) vim.treesitter.start(args.buf, 'fga') end";
        desc = "Highlight OpenFGA models with Tree-sitter";
      }
    ];
    userCommands = {
      LspRestart = {
        command = "lsp restart <args>";
        nargs = "*";
        desc = "Restart LSP clients attached to the current buffer";
      };
      LspInfo = {
        command = "checkhealth vim.lsp";
        desc = "Show LSP configuration and client information";
      };
    };
    plugins = {
      treesitter = {
        enable = true;
        settings = {
          highlight.enable = true;
          indent.enable = true;
        };
        folding.enable = false;
        grammarPackages = pkgs.vimPlugins.nvim-treesitter.allGrammars;
      };
      treesitter-context.enable = true;
      dap.enable = true;
      dap-ui.enable = true;
      lint.enable = true;
      haskell-tools.enable = true;
      luasnip.enable = true;
      lsp-lines = {
        enable = false;
        luaConfig.content = "vim.diagnostic.config({ virtual_lines = true, virtual_text = false })";
      };
      lsp-format = {
        enable = true;
        settings =
          let
            eslintFormat = {
              order = [ "eslint" ];
              sync = true;
            };
          in
          {
            javascript = eslintFormat;
            javascriptreact = eslintFormat;
            typescript = eslintFormat // {
              exclude = [ "tsc" ];
            };
            typescriptreact = eslintFormat // {
              exclude = [ "tsc" ];
            };
            svelte = eslintFormat // {
              exclude = [ "svelte" ];
            };
          };
      };
      none-ls = {
        # Active null-ls fork. Used to add non-LSP sources to LSP
        enable = true;
        sources.formatting = {
          prettier = {
            enable = true;
            disableTsServerFormatter = true;
            settings.filetypes = [
              "css"
              "html"
            ];
          };
        };
      };
      lsp = {
        enable = true;
        servers = {
          clangd = {
            enable = true;
            package = pkgs.libclang;
            cmd = [
              "${pkgs.libclang}/bin/clangd"
              "--background-index"
              # Query Nix's GCC wrappers for the C/C++ standard-library headers.
              "--query-driver=/nix/store/*-gcc-wrapper-*/bin/g++,/nix/store/*-gcc-wrapper-*/bin/gcc"
            ];
          };
          nil_ls.enable = true; # Lua
          tsc.enable = true; # Native TypeScript language server
          eslint = {
            enable = true; # Eslint
            filetypes = [
              "javascript"
              "javascriptreact"
              "typescript"
              "typescriptreact"
              "svelte"
            ];
            rootMarkers = [
              "eslint.config.js"
              "eslint.config.mjs"
              "eslint.config.cjs"
              "eslint.config.ts"
              "package.json"
              ".git"
            ];
            settings = {
              format.enable = true;
              packageManager = "pnpm";
              useESLintClass = true;
              workingDirectory.mode = "auto";
              codeActionOnSave = {
                enable = true;
                mode = "all";
              };
            };
            onAttach.function = ''
              client.server_capabilities.documentFormattingProvider = true
            '';
          };
          emmet_language_server.enable = true; # Emmet
          tailwindcss.enable = true; # Tailwindcss
          html.enable = true; # HTML
          cssls.enable = true; # CSS
          svelte = {
            # Svelte
            enable = true;
            rootMarkers = [ "svelte.config.js" ];
            onAttach.function = ''
              client.server_capabilities.documentFormattingProvider = false
            '';
          };
          tinymist = {
            enable = true;
            extraOptions = {
              # Stop at the nearest main.typ or Git boundary.
              root_markers = [ [ "main.typ" ".git" ] ];
              # Compile chapters in the context of the main document.
              on_init.__raw = ''
                function(client)
                  if not client.root_dir then return end
                  local main = vim.fs.joinpath(client.root_dir, "main.typ")
                  if vim.fn.filereadable(main) == 1 then
                    client:exec_cmd({
                      title = "Pin Typst main",
                      command = "tinymist.pinMain",
                      arguments = { main },
                    })
                  end
                end
              '';
            };
          };
          # basedpyright.enable = true; # Python
          pyrefly.enable = true; # Python
          # rust_analyzer = {
          #   enable = true;
          #   installCargo = false;
          #   installRustc = false;
          # }; # Rust
          bicep = {
            enable = true;
            package = stablePkgs.bicep-lsp;
          };
        };
        keymaps = {
          silent = true;
          extra = [
            {
              mode = "n";
              key = "<leader>f";
              action.__raw = ''
                function()
                  local eslint_filetypes = {
                    javascript = true,
                    javascriptreact = true,
                    typescript = true,
                    typescriptreact = true,
                    svelte = true,
                  }

                  if eslint_filetypes[vim.bo.filetype] then
                    vim.cmd("LspEslintFixAll")
                  else
                    vim.lsp.buf.format()
                  end
                end
              '';
              options.desc = "Format Document";
            }
          ];
          lspBuf = {
            gd = {
              action = "definition";
              desc = "Goto Definition";
            };
            gr = {
              action = "references";
              desc = "Goto References";
            };
            gD = {
              action = "declaration";
              desc = "Goto Declaration";
            };
            gI = {
              action = "implementation";
              desc = "Goto Implementation";
            };
            gT = {
              action = "type_definition";
              desc = "Type Definition";
            };
            K = {
              action = "hover";
              desc = "Hover";
            };
            "<leader>K" = {
              action = "signature_help";
              desc = "Signature Help";
            };
            "<leader>rn" = {
              action = "rename";
              desc = "Rename Symbol";
            };
            "<leader>ca" = {
              action = "code_action";
              desc = "Code Action";
            };
          };
          diagnostic = {
            "<leader>k" = {
              action = "open_float";
              desc = "Line Diagnostics";
            };
            "<leader>df" = {
              action = "open_float";
              desc = "Line Diagnostics";
            };
            "<leader>dn" = {
              action = "goto_next";
              desc = "Next Diagnostic";
            };
            "<leader>dN" = {
              action = "goto_prev";
              desc = "Previous Diagnostic";
            };
          };
        };
      };
      cmp = {
        enable = true;
        autoEnableSources = true;
        settings = {
          mapping = {
            "<C-Space>" = "cmp.mapping.complete()";
            "<C-d>" = "cmp.mapping.scroll_docs(-4)";
            "<C-e>" = "cmp.mapping.close()";
            "<C-f>" = "cmp.mapping.scroll_docs(4)";
            "<CR>" = "cmp.mapping.confirm({ select = true })";
            "<S-Tab>" = "cmp.mapping(cmp.mapping.select_prev_item(), {'i', 's'})";
            "<Tab>" = "cmp.mapping(cmp.mapping.select_next_item(), {'i', 's'})";
          };
          sources = [
            {
              name = "nvim_lsp";
            }
            {
              name = "luasnip";
            }
            {
              name = "path";
            }
            {
              name = "buffer";
            }
          ];
        };
      };
    };
    extraPlugins = with pkgs.vimPlugins; [
      # Package both the custom parser and its upstream highlighting queries.
      (pkgs.neovimUtils.grammarToPlugin fgaGrammar)
    ];
    keymaps = [
      {
        key = "<leader>hc";
        mode = "n";
        action.__raw = "vim.lsp.codelens.run";
        options.desc = "Run Haskell Code Lens";
      }
      {
        key = "<leader>hs";
        mode = "n";
        action = ":lua require('haskell-tools').hoogle.hoogle_signature()<CR>";
      }
      {
        key = "<leader>he";
        mode = "n";
        action = ":lua require('haskell-tools').lsp.buf_eval_all()<CR>";
      }
      {
        key = "<leader>hr";
        mode = "n";
        action = ":lua require('haskell-tools').repl.toggle()<CR>";
      }
    ];
  };
}
