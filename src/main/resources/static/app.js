document.getElementById("form").addEventListener("submit", async (event) => {
  event.preventDefault();
  const output = document.getElementById("message");
  const name = document.getElementById("name").value;
  try {
    const response = await fetch("/api/welcome?name=" + encodeURIComponent(name));
    if (!response.ok) throw new Error("Request failed");
    output.textContent = (await response.json()).message;
  } catch {
    output.textContent = "Something went wrong. Please try again.";
  }
});
