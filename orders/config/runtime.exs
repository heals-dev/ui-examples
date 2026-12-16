import Config

if url = System.get_env("HEALS_UI_MODEL_URL") do
  config :orders,
    model:
      {AgentKit.Model.OpenAI,
       base_url: url,
       model: System.fetch_env!("HEALS_UI_MODEL"),
       api_key_file: System.get_env("HEALS_UI_MODEL_KEY_FILE")}
end
