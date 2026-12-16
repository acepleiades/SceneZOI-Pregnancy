"use strict";

let version = "v1.0.3";
let bytes = 369459;

function showFileInfo() {
  const size = new Intl.NumberFormat(document.documentElement.lang, {
    style: "unit", unit: bytes >= 1e6 ? "megabyte" : "kilobyte",
    maximumFractionDigits: bytes >= 1e6 ? 1 : 0
  }).format(bytes / (bytes >= 1e6 ? 1e6 : 1000));
  document.querySelector("#file-info").textContent = version + " · ZIP · " + size;
}
showFileInfo();
document.addEventListener("site-language-change", showFileInfo);

// The HTML links directly to a verified Windows ZIP if the GitHub API is unavailable.
async function updateRelease() {
  const project = "acepleiades/SceneZOI-Pregnancy";
  const base = "https://github.com/" + project + "/releases";
  try {
    const response = await fetch("https://api.github.com/repos/" + project + "/releases/latest", {
      signal: AbortSignal.timeout(7000),
      headers: { Accept: "application/vnd.github+json" }
    });
    if (!response.ok) return;
    const release = await response.json();
    const tag = release.tag_name;
    if (release.prerelease || release.draft || !/^v?\d+\.\d+\.\d+$/.test(tag)) return;
    const name = "SceneZOI-Pregnancy-" + tag.replace(/^v/, "") + ".zip";
    const link = base + "/download/" + tag + "/" + name;
    const file = release.assets.find(asset => asset.name === name && asset.state === "uploaded"
      && asset.browser_download_url === link && Number.isSafeInteger(asset.size) && asset.size > 0);
    if (!file) return;
    version = tag;
    bytes = file.size;
    showFileInfo();
    document.querySelector("#download-link").href = link;
    document.querySelector("#release").href = base + "/tag/" + tag;
  } catch {
    // The original version, size, release notes and download still match.
  }
}
updateRelease();

// Preview one choice card and its possible Relationship Log entries in place.
const question = document.querySelector(".decision");
const answers = document.querySelector(".answers");
const log = document.getElementById("log");
let lastChoice;
answers.hidden = false;

for (const button of answers.querySelectorAll("button")) {
  button.addEventListener("click", () => {
    lastChoice = button;
    for (const entry of log.querySelectorAll(":scope > div")) {
      entry.hidden = entry.id !== button.dataset.reply;
    }
    question.hidden = true;
    log.hidden = false;
    log.querySelector("h3").focus({ preventScroll: true });
  });
}
log.querySelector(".back").addEventListener("click", () => {
  log.hidden = true;
  question.hidden = false;
  lastChoice.focus({ preventScroll: true });
});
