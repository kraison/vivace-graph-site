# Try it, part 3: agent memory (content/try/agent.md).  The page shows
# each region.  scripts/check-guide.sh runs the build region; the add
# region needs an MCP client, so guide/3-agent-check.lisp starts the
# server with the settings it reads from that region and makes the
# conversation's tool calls itself.

# step: build
sbcl --dynamic-space-size 4096 --non-interactive \
     --eval '(ql:quickload (list :cl-llm/agent/mcp :cl-llm/agent/prolog))'

# step: add
claude mcp add --scope local vivace-memory -- env \
  CL_LLM_MEMORY_QUERY_TOOL=1 \
  CL_LLM_MEMORY_PRODUCER=claude-code/try \
  CL_LLM_MEMORY_STORE=/tmp/vivace-try/memory/store/ \
  CL_LLM_MEMORY_SYSTEM=/tmp/vivace-try/memory/system/ \
  CL_LLM_MEMORY_CLOCK=/tmp/vivace-try/memory/clock/ \
  ~/quicklisp/local-projects/cl-llm/scripts/run-memory-mcp.sh
