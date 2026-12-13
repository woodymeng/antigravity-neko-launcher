// Run in the bundled splash document. The same timeline drives AVPlayer on Mac.
function playWindowsSequence(cfg) {
  const send = message => window.chrome.webview.postMessage(message);
  const art = document.getElementById("fallbackArt");
  document.getElementById("fallbackImg").src = "../trio.jpg";
  art.classList.add("active");

  const movie = document.createElement("video");
  movie.style.cssText = "position:absolute;inset:0;width:100%;height:100%;object-fit:cover;pointer-events:none";
  movie.muted = !cfg.soundEnabled;
  movie.volume = cfg.volume * 0.65;
  movie.preload = "auto";
  movie.disablePictureInPicture = true;
  art.after(movie);
  const voice = cfg.voice ? new Audio(cfg.voice) : null;
  let started = false, failed = false, done = false;
  function finish() {
    if (done) return;
    done = true;
    send("handoff-ready");
  }
  function fallback() {
    if (failed) return;
    failed = true;
    movie.pause();
    movie.remove();
    if (started) {
      art.classList.add("zoom");
      setTimeout(finish, 4200);
    }
  }
  function checkTime() {
    if (failed || done) return;
    if (movie.currentTime > 0 && movie.currentTime >= movie.duration - cfg.handoffLeadSec) {
      send("played");
      finish();
    } else {
      requestAnimationFrame(checkTime);
    }
  }
  movie.addEventListener("error", fallback);
  movie.addEventListener("ended", () => { send("played"); finish(); });
  if (cfg.smoke) {
    for (const event of ["loadedmetadata", "playing", "error", "stalled", "ended"]) {
      movie.addEventListener(event, () => send(event + " " + (movie.error?.message || movie.currentTime)));
    }
    send("document " + document.visibilityState);
  }
  movie.src = cfg.video;
  function speak() {
    const synth = window.speechSynthesis;
    const local = synth?.getVoices().find(v => v.localService && /^zh[-_]CN/i.test(v.lang));
    if (!local) return;
    const line = new SpeechSynthesisUtterance("极其～");
    line.voice = local;
    line.volume = cfg.volume;
    line.pitch = 1.32;
    synth.speak(line);
  }
  if (cfg.soundEnabled && !voice) window.speechSynthesis?.getVoices();
  window.__windowsLauncher = action => {
    if (action === "start-video") {
      started = true;
      if (failed) {
        art.classList.add("zoom");
        setTimeout(finish, 4200);
        return;
      }
      movie.play().catch(fallback);
      requestAnimationFrame(checkTime);
      setTimeout(() => { if (!movie.currentTime) fallback(); }, 1800);
    } else if (action === "speak-jiqi" && cfg.soundEnabled) {
      if (voice) {
        voice.volume = cfg.volume;
        voice.play().catch(speak);
      } else speak();
    } else send(action);
  };
  window.__bootSequence({ ...cfg, hasVideo: true });
}
