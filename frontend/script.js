// Replace with your Lambda Function URL (terraform output: lambda_function_url)
const API_URL = "REPLACE_WITH_LAMBDA_FUNCTION_URL/ask";

const form = document.getElementById("ask-form");
const questionInput = document.getElementById("question");
const submitBtn = document.getElementById("submit-btn");
const answerBox = document.getElementById("answer-box");
const errorBox = document.getElementById("error-box");

form.addEventListener("submit", async (e) => {
  e.preventDefault();
  const question = questionInput.value.trim();
  if (!question) return;

  answerBox.classList.add("hidden");
  errorBox.classList.add("hidden");
  submitBtn.disabled = true;
  submitBtn.textContent = "Thinking...";

  try {
    const res = await fetch(API_URL, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ question }),
    });

    if (!res.ok) {
      const err = await res.json().catch(() => ({}));
      throw new Error(err.detail || `Request failed (${res.status})`);
    }

    const data = await res.json();
    answerBox.textContent = data.answer;
    answerBox.classList.remove("hidden");
  } catch (err) {
    errorBox.textContent = err.message || "Something went wrong.";
    errorBox.classList.remove("hidden");
  } finally {
    submitBtn.disabled = false;
    submitBtn.textContent = "Ask";
  }
});
