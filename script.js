const slides = Array.from(document.querySelectorAll(".slide"));
const progress = document.getElementById("progress");
const counter = document.getElementById("counter");
const nextBtn = document.getElementById("nextBtn");
const prevBtn = document.getElementById("prevBtn");

let current = 0;
let isLocked = false;
let touchStartX = 0;
let lastWheelTime = 0;

function seedPacketStreams() {
  const streams = document.querySelectorAll(".packet-stream");
  streams.forEach((stream) => {
    for (let i = 0; i < 11; i += 1) {
      const packet = document.createElement("span");
      packet.className = "packet";
      packet.style.setProperty("--packet-top", `${8 + Math.random() * 84}%`);
      packet.style.setProperty("--packet-delay", `${Math.random() * 7.2}s`);
      packet.style.setProperty("--packet-dur", `${6 + Math.random() * 5.5}s`);
      stream.appendChild(packet);
    }
  });
}

function updateUi() {
  const total = slides.length;
  counter.textContent = `${current + 1} / ${total}`;
  progress.style.width = `${((current + 1) / total) * 100}%`;
}

function activateSlide(nextIndex, direction) {
  if (isLocked || nextIndex === current || nextIndex < 0 || nextIndex >= slides.length) {
    return;
  }

  isLocked = true;
  const oldSlide = slides[current];
  const newSlide = slides[nextIndex];

  oldSlide.classList.remove("is-active");
  oldSlide.classList.toggle("from-left", direction > 0);
  newSlide.classList.toggle("from-left", direction < 0);
  newSlide.classList.add("is-active");

  current = nextIndex;
  updateUi();

  setTimeout(() => {
    slides.forEach((slide) => slide.classList.remove("from-left"));
    isLocked = false;
  }, 570);
}

function nextSlide() {
  activateSlide(current + 1, 1);
}

function prevSlide() {
  activateSlide(current - 1, -1);
}

nextBtn.addEventListener("click", nextSlide);
prevBtn.addEventListener("click", prevSlide);

window.addEventListener("keydown", (event) => {
  if (["ArrowRight", "PageDown", " ", "Enter"].includes(event.key)) {
    event.preventDefault();
    nextSlide();
  }
  if (["ArrowLeft", "PageUp", "Backspace"].includes(event.key)) {
    event.preventDefault();
    prevSlide();
  }
});

window.addEventListener(
  "wheel",
  (event) => {
    const now = performance.now();
    if (now - lastWheelTime < 580) {
      return;
    }
    lastWheelTime = now;

    if (event.deltaY > 20) {
      nextSlide();
    } else if (event.deltaY < -20) {
      prevSlide();
    }
  },
  { passive: true }
);

window.addEventListener("touchstart", (event) => {
  touchStartX = event.changedTouches[0].clientX;
});

window.addEventListener("touchend", (event) => {
  const dx = event.changedTouches[0].clientX - touchStartX;
  if (Math.abs(dx) < 45) {
    return;
  }
  if (dx < 0) {
    nextSlide();
  } else {
    prevSlide();
  }
});

function initNetworkCanvas() {
  const canvas = document.getElementById("network-canvas");
  const ctx = canvas.getContext("2d");

  const dots = [];
  const DOT_COUNT = 30;

  function resize() {
    canvas.width = window.innerWidth;
    canvas.height = window.innerHeight;
  }

  function createDots() {
    dots.length = 0;
    for (let i = 0; i < DOT_COUNT; i += 1) {
      dots.push({
        x: Math.random() * canvas.width,
        y: Math.random() * canvas.height,
        vx: (Math.random() - 0.5) * 0.35,
        vy: (Math.random() - 0.5) * 0.35,
      });
    }
  }

  function step() {
    ctx.clearRect(0, 0, canvas.width, canvas.height);

    dots.forEach((dot) => {
      dot.x += dot.vx;
      dot.y += dot.vy;

      if (dot.x < 0 || dot.x > canvas.width) dot.vx *= -1;
      if (dot.y < 0 || dot.y > canvas.height) dot.vy *= -1;
    });

    for (let i = 0; i < dots.length; i += 1) {
      const a = dots[i];
      ctx.beginPath();
      ctx.arc(a.x, a.y, 2.1, 0, Math.PI * 2);
      ctx.fillStyle = "rgba(12, 95, 130, 0.42)";
      ctx.fill();

      for (let j = i + 1; j < dots.length; j += 1) {
        const b = dots[j];
        const dx = a.x - b.x;
        const dy = a.y - b.y;
        const dist = Math.sqrt(dx * dx + dy * dy);
        if (dist < 180) {
          ctx.beginPath();
          ctx.moveTo(a.x, a.y);
          ctx.lineTo(b.x, b.y);
          const alpha = 1 - dist / 180;
          ctx.strokeStyle = `rgba(11, 181, 169, ${alpha * 0.22})`;
          ctx.lineWidth = 1;
          ctx.stroke();
        }
      }
    }

    requestAnimationFrame(step);
  }

  resize();
  createDots();
  step();

  window.addEventListener("resize", () => {
    resize();
    createDots();
  });
}

seedPacketStreams();
initNetworkCanvas();
updateUi();
