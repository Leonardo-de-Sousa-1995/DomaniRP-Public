const config = window.DomaniLoadscreenConfig || {};
const $ = (id) => document.getElementById(id);

$("serverName").textContent = config.serverName || "DOMANI ROLEPLAY";
$("tagline").textContent = config.tagline || "Cada escolha tem o seu preço.";
$("chapterOne").textContent = config.chapterOne || "Tentou vestir a farda.";
$("chapterTwo").textContent = config.chapterTwo || "Conheceu o peso das ruas.";
$("chapterThree").textContent = config.chapterThree || "Escolheu o próprio amanhã.";
$("discord").textContent = config.discord || "SEU_DISCORD";
$("instagram").textContent = config.instagram || "@seu_servidor";
$("tiktok").textContent = config.tiktok || "@seu_servidor";

const video = $("backgroundVideo");
if (config.backgroundVideo && config.backgroundVideo.enabled && config.backgroundVideo.file) {
    video.src = config.backgroundVideo.file;
    video.classList.add("active");
}

const music = $("music");
let userPausedMusic = false;

function safePlayMusic() {
    if (!config.music || !config.music.enabled || !config.music.file) return;
    if (userPausedMusic) return;

    music.volume = Number(config.music.volume || 0.12);
    music.loop = true;

    if (music.paused) {
        music.play().catch(() => {});
    }
}

if (config.music && config.music.enabled && config.music.file) {
    music.src = config.music.file;
    music.volume = Number(config.music.volume || 0.12);
    music.loop = true;
    music.autoplay = true;
    music.preload = "auto";

    music.addEventListener("ended", () => {
        if (!userPausedMusic) {
            music.currentTime = 0;
            safePlayMusic();
        }
    });

    music.addEventListener("pause", () => {
        // Se a pausa foi causada pelo navegador/loading, tentamos retomar.
        // Se foi causada pelo jogador apertando P, userPausedMusic vira true.
        setTimeout(() => {
            if (!userPausedMusic) safePlayMusic();
        }, 1200);
    });

    const firstInteractionPlay = () => {
        userPausedMusic = false;
        safePlayMusic();
        document.removeEventListener("click", firstInteractionPlay);
        document.removeEventListener("keydown", firstInteractionPlay);
    };

    document.addEventListener("click", firstInteractionPlay);
    document.addEventListener("keydown", firstInteractionPlay);

    setTimeout(safePlayMusic, 300);
    setTimeout(safePlayMusic, 1200);
    setTimeout(safePlayMusic, 3000);

    // Fallback: em algumas loadscreens o autoplay inicia e pausa sozinho.
    // Este watchdog mantém a música ativa enquanto o jogador não pausar manualmente.
    setInterval(() => {
        if (!userPausedMusic && music.paused) {
            safePlayMusic();
        }
    }, 2500);

    document.addEventListener("keypress", (event) => {
        if (event.key === "p" || event.key === "P") {
            if (music.paused) {
                userPausedMusic = false;
                safePlayMusic();
            } else {
                userPausedMusic = true;
                music.pause();
            }
        }

        if (event.key === "+") {
            music.volume = Math.min(1, music.volume + 0.05);
        }

        if (event.key === "-") {
            music.volume = Math.max(0, music.volume - 0.05);
        }
    });
}

let progress = 0;
let usingRealProgress = false;
let fakeProgressTimer = null;

function setProgress(value) {
    progress = Math.max(progress, Math.min(value, 100));
    $("loadingFill").style.width = `${progress}%`;
    $("loadingPercent").textContent = `${Math.floor(progress)}%`;
}

function fakeProgress() {
    if (usingRealProgress || progress >= 99) return;

    setProgress(progress + Math.random() * 4.5 + 1.2);
    fakeProgressTimer = setTimeout(fakeProgress, Math.random() * 620 + 360);
}

fakeProgress();

window.addEventListener("message", (event) => {
    const data = event.data || {};

    if (data.eventName === "loadProgress") {
        usingRealProgress = true;

        if (fakeProgressTimer) {
            clearTimeout(fakeProgressTimer);
            fakeProgressTimer = null;
        }

        setProgress(Math.floor((data.loadFraction || 0) * 100));
    }
});
