;;; The manifest: which repositories the site publishes, at which ref,
;;; and which of their files become which pages.  Read by
;;; vgsite:read-manifest; the format is the build plan's Task 1.
;;; Every ref is a release tag; scripts/deploy.sh refuses a branch.

(:base-url "https://www.chatsubolabs.com/vivace-graph/"

 :public-repos ("vivace-graph" "cl-llm" "cl-temporal-extent"
                "vivace-cabinet" "cl-mcp" "cl-mcp-server" "opsis" "telos"
                "vivace-graph-site" "cl-kyoto-cabinet")

 :repos
 ((:name "vivace-graph"
   :url "https://github.com/kraison/vivace-graph"
   :ref "v5.3.1"
   :pages (("README.md" :section "docs" :slug "_index"
                        :title "VivaceGraph")
           ;; Split: a section of its own at docs/manual/.
           ("docs/vivace-graph-v3-doc.org" :section "docs" :slug "manual"
                                           :split :chapters
                                           :title "The Developer's Manual"
                                           :weight 10)
           ("docs/rules.md" :section "docs" :title "Rules" :weight 20)
           ("docs/time-travel.md" :section "docs" :title "Time travel"
                                  :weight 30)
           ("docs/guarded-query.md" :section "docs"
                                    :title "Guarded queries" :weight 40)
           ("docs/architecture.md" :section "docs" :title "Architecture"
                                   :weight 50))
   :assets ("docs/architecture/*.svg")
   :changelog "CHANGELOG.md"
   :wiki "wiki/vivace-graph/Home.md"
   :api (:systems ("graph-db" "graph-db/spacetime" "graph-db/rules")
         :packages ("GRAPH-DB" "GRAPH-DB.QUERY" "GRAPH-DB.SPACETIME"
                    "GRAPH-DB.RULES")))

  (:name "cl-llm"
   :url "https://github.com/kraison/cl-llm"
   :ref "v0.1.0"
   :pages (("README.md" :section "libraries/cl-llm" :slug "_index"
                        :title "cl-llm")
           ("docs/agent-memory.md" :section "libraries/cl-llm" :weight 10)
           ("docs/agent-tools.md" :section "libraries/cl-llm" :weight 20)
           ("docs/agent-harness.md" :section "libraries/cl-llm" :weight 30)
           ("docs/conversations.md" :section "libraries/cl-llm" :weight 40)
           ("docs/evidence-bundle.md" :section "libraries/cl-llm"
                                      :weight 50))
   :api (:systems ("cl-llm" "cl-llm/memory")
         :packages ("CL-LLM" "CL-LLM.MEMORY")))

  (:name "cl-temporal-extent"
   :url "https://github.com/kraison/cl-temporal-extent"
   :ref "v0.5.0"
   :pages (("README.md" :section "libraries/cl-temporal-extent"
                        :slug "_index" :title "cl-temporal-extent"))
   :changelog "CHANGELOG.md"
   :api (:systems ("cl-temporal-extent") :packages ("TEMPORAL-EXTENT")))

  (:name "vivace-cabinet"
   :url "https://github.com/kraison/vivace-cabinet"
   :ref "v0.1.0"
   :pages (("README.md" :section "libraries/vivace-cabinet" :slug "_index"
                        :title "vivace-cabinet")
           ("docs/conformance.md" :section "libraries/vivace-cabinet"
                                  :weight 10)
           ("docs/benchmarks/README.md" :section "libraries/vivace-cabinet"
                                        :slug "benchmarks"
                                        :title "Benchmarks" :weight 20)
           ("docs/provenance.md" :section "libraries/vivace-cabinet"
                                 :weight 30))
   :api (:systems ("vivace-cabinet") :packages ("VIVACE-CABINET")))

  (:name "cl-mcp"
   :url "https://github.com/kraison/cl-mcp"
   :ref "v0.3.0"
   :pages (("README.md" :section "libraries/cl-mcp" :slug "_index"
                        :title "cl-mcp"))
   :api (:systems ("cl-mcp" "cl-mcp/client")
         :packages ("CL-MCP" "CL-MCP.CLIENT")))

  (:name "cl-mcp-server"
   :url "https://github.com/kraison/cl-mcp-server"
   :ref "v0.4.4"
   :pages (("README.md" :section "libraries/cl-mcp-server" :slug "_index"
                        :title "cl-mcp-server")
           ("docs/quickstart.md" :section "libraries/cl-mcp-server"
                                 :weight 10)
           ("docs/tutorials/*.md"
            :section "libraries/cl-mcp-server/tutorials")
           ("docs/how-to/*.md" :section "libraries/cl-mcp-server/how-to")
           ("docs/reference/*.md"
            :section "libraries/cl-mcp-server/reference")
           ("docs/explanation/*.md"
            :section "libraries/cl-mcp-server/explanation")))

  ;; Fetched as a source only: cl-mcp loads opsis/conditions, so the
  ;; API reference's child image needs it on the registry.
  (:name "opsis"
   :url "https://github.com/kraison/opsis"
   :ref "v0.1.0")))
