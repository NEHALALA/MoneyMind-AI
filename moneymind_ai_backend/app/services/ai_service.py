
import os
import traceback

from dotenv import load_dotenv
from google import genai

load_dotenv()


def generate_ai_response(prompt: str) -> str:
    api_key = os.getenv("GEMINI_API_KEY")
    model = os.getenv("GEMINI_MODEL", "gemini-2.5-flash")

    if not api_key:
        raise RuntimeError(
            "GEMINI_API_KEY is missing from the backend .env file."
        )

    try:
        client = genai.Client(api_key=api_key)

        response = client.models.generate_content(
            model=model,
            contents=prompt,
        )

        answer = response.text

        if not answer:
            raise RuntimeError(
                "Gemini returned an empty response."
            )

        return answer

    except Exception as exc:
        print("\n--- Gemini API error ---")
        print(f"Error type: {type(exc).__name__}")
        print(f"Error details: {exc}")
        traceback.print_exc()
        print("--- End Gemini API error ---\n")
        raise



def test_gemini_connection() -> None:
    api_key = os.getenv("GEMINI_API_KEY")
    model = os.getenv("GEMINI_MODEL", "gemini-2.5-flash")

    print("API key loaded:", bool(api_key))
    print("Model configured:", model)

    if not api_key:
        raise RuntimeError("GEMINI_API_KEY is missing.")

    client = genai.Client(api_key=api_key)
    response = client.models.generate_content(
        model=model,
        contents="Reply with exactly: Gemini connection successful",
    )

    print("Gemini response:", response.text)
