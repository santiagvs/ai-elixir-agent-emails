defmodule AgentLab.LLM do
  @moduledoc """
  Client for communicating with the language model
  """

  alias AgentLab.LLM.{Message, Response}

  @default_temperature 0.2
  @default_max_tokens 1024
  @receive_timeout 60_000

  @doc """
  Sends a single user prompt and returns the generated text.
  """
  @spec complete(String.t()) :: {:ok, String.t()} | {:error, term()}
  def complete(prompt) when is_binary(prompt) do
    messages = [Message.user(prompt)]

    with {:ok, response} <- chat(messages) do
      Response.extract_content(response)
    end
  end

  @doc """
  Sends a list of messages and returns the decoded API response.
  """
  @spec chat([Message.t()], keyword()) ::
          {:ok, map()} | {:error, term()}
  def chat(messages, opts \\ [])
      when is_list(messages) and is_list(opts) do
    payload = build_payload(messages, opts)

    case Req.post(endpoint(),
           auth: {:bearer, api_key()},
           headers: [{"accept", "application/json"}],
           json: payload,
           receive_timeout: @receive_timeout,
           retry: false
         ) do
      {:ok, %Req.Response{status: 200, body: body}}
      when is_map(body) ->
        {:ok, body}

      {:ok, %Req.Response{status: 200}} ->
        {:error, :invalid_response_body}

      {:ok, %Req.Response{status: status, body: body}} ->
        {:error, {:http_error, status, body}}

      {:error, reason} ->
        {:error, {:transport_error, reason}}
    end
  end

  defp build_payload(messages, opts) do
    payload = %{
      model: model(),
      messages: messages,
      temperature:
        Keyword.get(
          opts,
          :temperature,
          @default_temperature
        ),
      max_tokens:
        Keyword.get(
          opts,
          :max_tokens,
          @default_max_tokens
        ),
      stream: false,
      chat_template_kwargs: %{
        enable_thinking:
          Keyword.get(
            opts,
            :enable_thinking,
            false
          )
      }
    }

    case Keyword.get(opts, :tools, []) do
      [] ->
        payload

      tools ->
        Map.merge(payload, %{
          tools: tools,
          tool_choice: Keyword.get(opts, :tool_choice, "auto")
        })
    end
  end

  defp endpoint do
    base_url = System.fetch_env!("LLM_BASE_URL")

    String.trim_trailing(base_url, "/") <> "/chat/completions"
  end

  defp api_key do
    System.fetch_env!("NVIDIA_API_KEY")
  end

  defp model do
    System.fetch_env!("LLM_MODEL")
  end
end
