const CONFIG_URL = "config.json"
const VIEWER_URL = "/"
const READINESS_URLS = ["/health", "/agent/health", VIEWER_URL]
const POLL_INTERVAL_MILLISECONDS = 10000
const POLL_LIMIT_MILLISECONDS = 10 * 60 * 1000

const startButton = document.getElementById("start")
const statusLine = document.getElementById("status")
const viewerLink = document.getElementById("viewer-link")
const demoPrompt = document.getElementById("prompt").value
const viewerUrlWithPrompt = `${VIEWER_URL}?${new URLSearchParams({ prompt: demoPrompt })}`

function formatHour(hour) {
  return `${String(hour).padStart(2, "0")}:00`
}

async function stackIsReady() {
  const responses = await Promise.all(
    READINESS_URLS.map((url) => fetch(url, { cache: "no-store" }).catch(() => null)),
  )
  return responses.every((response) => response !== null && response.ok)
}

function showViewerLink() {
  viewerLink.href = viewerUrlWithPrompt
  viewerLink.hidden = false
  startButton.hidden = true
}

async function pollUntilReady() {
  const deadline = Date.now() + POLL_LIMIT_MILLISECONDS
  while (Date.now() < deadline) {
    if (await stackIsReady()) {
      statusLine.textContent = "The demo is up. Sign in, then send the prompt in the chat box."
      showViewerLink()
      window.location.assign(viewerUrlWithPrompt)
      return
    }
    await new Promise((resolve) => setTimeout(resolve, POLL_INTERVAL_MILLISECONDS))
  }
  statusLine.textContent = "The demo did not come up within ten minutes. Try again later."
  startButton.disabled = false
}

async function startDemo(config) {
  startButton.disabled = true
  statusLine.textContent = "Starting the servers. This takes two to three minutes."
  const response = await fetch(config.wakeUrl, { method: "POST" })
  if (!response.ok) {
    statusLine.textContent = `The start request failed with status ${response.status}.`
    startButton.disabled = false
    return
  }
  await pollUntilReady()
}

async function main() {
  const config = await (await fetch(CONFIG_URL, { cache: "no-store" })).json()
  document.getElementById("hours").textContent =
    `The servers run from ${formatHour(config.morningHour)} to ${formatHour(config.nightlyHour)} ${config.timezone} time. ` +
    `Outside those hours the start button wakes them, and they stop again after ${config.idleMinutes} minutes with no chat.`

  if (await stackIsReady()) {
    statusLine.textContent = "The demo is running. Open the viewer, sign in, then send the prompt in the chat box."
    showViewerLink()
    return
  }
  startButton.addEventListener("click", () => startDemo(config))
}

main()
