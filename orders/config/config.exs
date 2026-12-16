import Config

# The demo's model: HEALS_UI_MODEL_URL and HEALS_UI_MODEL for any
# OpenAI-compatible server (Ollama, vLLM, a hosted one); otherwise a
# keyword model that needs nothing (Orders.DemoModel).
config :orders, port: 4100

import_config "#{config_env()}.exs"
