// Sunny Square Chess — Interactive Prototype UI Controller

// ==================== PRETEND CHARACTERS ====================
const CHARACTERS = [
  {
    id: "pip",
    name: "Pip",
    role: "The Curious Beginner",
    elo: 400,
    stars: "★☆☆☆☆",
    style: "balanced",
    img: "assets/characters/pip.jpg",
    badgeClass: "badge-blue",
    tags: ["Playful", "Pawn Pusher", "Great First Match"],
    quote: "Hi! I just learned how the horsey jumps! Let's have fun!",
    openings: ["Center Pawn Fun", "Four Knights"],
    lines: {
      start: "Hi! I'm Pip! Click any white piece to see glowing dots where it can go!",
      playerMove: ["Ooh, cool move!", "Wait, can your piece go there? Nice!", "Hmm, let me think..."],
      playerCapture: ["Whoa, you got my piece! Good eye!", "Hey! My poor pawn!", "Nice capture!"],
      botCapture: ["Hehe, I found a free snack!", "Boop! Got one!"],
      check: ["Eek! My king is in check! Gotta hide!", "Whoa, watch out, Mr. King!"],
      win: "Yaaay, you beat me! You're getting super good at chess! 🎉"
    }
  },
  {
    id: "sunny",
    name: "Sunny",
    role: "The Knight Hopper",
    elo: 700,
    stars: "★★☆☆☆",
    style: "tricky",
    img: "assets/characters/sunny.jpg",
    badgeClass: "badge-gold",
    tags: ["Knight Forks", "Tricky", "Energetic"],
    quote: "Watch out for my knights—they love to leap over everything!",
    openings: ["Italian Game", "Two Knights"],
    lines: {
      start: "Ready to hop? Watch my knights closely—they're super bouncy!",
      playerMove: ["Ooh, clever!", "Nice one—now watch this hop!", "I see what you're planning!"],
      playerCapture: ["Aw man, you spotted that!", "Nice grab!"],
      botCapture: ["Hoppity-hop, captured!", "Aha! Sneaky capture!"],
      check: ["Check?! Whoa, nice attack!", "Uh oh, time to protect my king!"],
      win: "Awesome game! You out-hopped my knights! 🏆"
    }
  },
  {
    id: "maya",
    name: "Captain Maya",
    role: "The Bold Explorer",
    elo: 1000,
    stars: "★★★☆☆",
    style: "aggressive",
    img: "assets/characters/maya.jpg",
    badgeClass: "badge-teal",
    tags: ["Aggressive", "Fast Attacks", "Brave Gambits"],
    quote: "Full speed ahead! Let's castle early and launch an adventure!",
    openings: ["King's Gambit", "Scotch Game"],
    lines: {
      start: "Ahoy, challenger! I love fast attacks—keep your king safe!",
      playerMove: ["Brave move!", "Setting sail for the center—I like it!", "Here comes my counterattack!"],
      playerCapture: ["Direct hit! Great tactics!", "Oof, you got through my shields!"],
      botCapture: ["Charge! Taking the treasure!", "Aha! Bold strike!"],
      check: ["Check on the captain! Impressive!", "All hands on deck—protect the king!"],
      win: "Hats off to you, Captain! That was an epic victory! ⛵"
    }
  },
  {
    id: "barnaby",
    name: "Prof. Barnaby",
    role: "The Wise Chess Mentor",
    elo: 1350,
    stars: "★★★★☆",
    style: "solid",
    img: "assets/characters/barnaby.jpg",
    badgeClass: "badge-purple",
    tags: ["Solid", "Classic Openings", "Patient"],
    quote: "Good chess is like building a cozy castle—every piece helps its neighbor.",
    openings: ["Queen's Gambit", "London System"],
    lines: {
      start: "Splendid to play with you! Remember to control the center and guard your pieces.",
      playerMove: ["Very thoughtful indeed.", "A classical idea—splendid!", "Let us see how this unfolds."],
      playerCapture: ["Well spotted, young master!", "Aha, a sharp tactical eye!"],
      botCapture: ["Excuse me, I'll borrow this piece.", "Always check which pieces are guarded!"],
      check: ["Oh my, a check! Well played!", "Careful, my spectacles nearly slipped!"],
      win: "Marvelous play! You have earned top marks today! 🎓"
    }
  },
  {
    id: "zara",
    name: "Zara",
    role: "The Star Tactician",
    elo: 1700,
    stars: "★★★★★",
    style: "balanced",
    img: "assets/characters/zara.jpg",
    badgeClass: "badge-coral",
    tags: ["Club Champ", "Sharp Tactics", "Big Challenge"],
    quote: "Think you can spot a 2-move combo? Bring your best strategy!",
    openings: ["Sicilian Defense", "Ruy Lopez"],
    lines: {
      start: "Let's see what you've got! Stay sharp and watch the whole board.",
      playerMove: ["Ooh, solid move.", "Nice—keeping me on my toes!", "Interesting choice!"],
      playerCapture: ["Whoa, nice combo! Respect!", "Good catch—didn't expect that!"],
      botCapture: ["Snagged it! Watch those loose pieces.", "Tactics time!"],
      check: ["Nice check! Turning up the heat!", "Ooh, spicy!"],
      win: "No way—you beat the club champ! Huge GG! 🌟"
    }
  }
];

const COACH_LEO = {
  id: "leo",
  name: "Coach Leo",
  role: "Dynamic Skill Coach",
  elo: 650,
  isDynamic: true,
  style: "balanced",
  img: "assets/characters/leo.jpg",
  badgeClass: "badge-teal",
  lines: {
    start: "Hey champ! I'll match your level as we play. Tap Hint anytime if you want a clue!",
    playerMove: ["Love how you're thinking!", "Nice move! Keeping your pieces active!", "Great focus!"],
    playerCapture: ["Boom! Great eye spotting that capture!", "Awesome tactics!"],
    botCapture: ["Watch out—that piece was unguarded! Want to try Undo or keep going?", "Got one! See if you can win one back!"],
    check: ["Check!! Way to put pressure on my king!", "Nice check—you're playing great!"],
    win: "YES!! You won! Next time I'll level up a tiny bit to keep it fun! 🎉"
  }
};

const CUSTOM_TIERS = [
  { level: 1, elo: 350, name: "Sprout", desc: "Super gentle—great for learning how every piece moves!" },
  { level: 2, elo: 520, name: "Pawn Pal", desc: "Makes friendly moves and leaves lots of fun captures to find." },
  { level: 3, elo: 700, name: "Knight Hopper", desc: "Knows basic captures and forks, while still giving you great chances." },
  { level: 4, elo: 880, name: "Castle Builder", desc: "Develops pieces and castles early—a fun step-up challenge!" },
  { level: 5, elo: 1050, name: "Board Explorer", desc: "Spots simple 1-move threats and plays real openings." },
  { level: 6, elo: 1220, name: "Tactics Scout", desc: "Watches for pins, forks, and undefended pieces." },
  { level: 7, elo: 1400, name: "Club Captain", desc: "Strong intermediate opponent with solid plans." },
  { level: 8, elo: 1600, name: "Strategy Wizard", desc: "Tough club player who punishes mistakes quickly." },
  { level: 9, elo: 1850, name: "Tournament Star", desc: "Sharp, disciplined, and hard to outsmart!" },
  { level: 10, elo: 2100, name: "Grandmaster Quest", desc: "Ultimate boss level for fearless chess heroes!" }
];

// ==================== KID-FRIENDLY OPENINGS ====================
const OPENINGS = [
  {
    id: "italian",
    eco: "C50 · Italian Game",
    title: "The Classic Castle Dash",
    summary: "Control the center, bring out your knight and bishop, and get ready to castle safely!",
    moves: ["e2e4", "e7e5", "g1f3", "b8c6", "f1c4", "f8c5"],
    notes: [
      "Ready to learn the Italian Game? Click Next to see how both sides race for the center!",
      "1. e4 — Claim the middle of the board right away and open doors for your queen and bishop!",
      "1... e5 — Black grabs a fair share of the center too.",
      "2. Nf3 — Jump your knight toward the middle AND attack Black's e5 pawn at the same time!",
      "2... Nc6 — Black brings out a knight to protect their e5 pawn. Smart defense!",
      "3. Bc4 — Aim your bishop right at f7 (Black's weakest square near the king) and clear the path to castle!",
      "3... Bc5 — Both sides have active pieces and can castle on the very next move. Awesome opening!"
    ]
  },
  {
    id: "london",
    eco: "D02 · London System",
    title: "The Cozy Pyramid",
    summary: "Build a super strong, safe pawn triangle that works against almost anything!",
    moves: ["d2d4", "d7d5", "c1f4", "g8f6", "e2e3", "e7e6", "g1f3"],
    notes: [
      "The London System is a favorite for kids because you build the same cozy fortress every game!",
      "1. d4 — Stake out the center with your queen's pawn.",
      "1... d5 — Black mirrors you in the center.",
      "2. Bf4 — Bring your dark-squared bishop OUTSIDE the pawn chain before closing the door!",
      "2... Nf6 — Black develops a knight toward the center.",
      "3. e3 — Now build the cozy pyramid! Your pawn guards d4 and opens the path for your other bishop.",
      "3... e6 — Black prepares to bring out their bishop.",
      "4. Nf3 — Knight joins the team! Next you can play Bd3 and O-O for a rock-solid castle."
    ]
  },
  {
    id: "scholars-defense",
    eco: "C20 · Stop the Early Queen!",
    title: "Defeat the Sneaky Queen Trap",
    summary: "Learn how to calmly block Scholar's Mate and chase an early enemy queen away!",
    moves: ["e2e4", "e7e5", "d1h5", "b8c6", "f1c4", "g7g6", "h5f3", "g8f6"],
    notes: [
      "Ever lost super fast to an opponent bringing out their Queen on move 2? Here's how to beat it!",
      "1. e4 — White opens the center.",
      "1... e5 — Black plays solidly in the center.",
      "2. Qh5?! — Watch out! White's queen is attacking your e5 pawn right away!",
      "2... Nc6 — Stay calm! Protect the e5 pawn FIRST (don't push g6 yet or Qxe5+ wins your rook!).",
      "3. Bc4 — Danger! White is threatening Qxf7# checkmate!",
      "3... g6! — Awesome move! You block the checkmate AND kick the queen away at the same time!",
      "4. Qf3 — White tries again, aiming at f7.",
      "4... Nf6! — Slam the door shut! Now f7 is safe, your knights are out, and White wasted time moving their queen!"
    ]
  },
  {
    id: "queens-gambit",
    eco: "D06 · Queen's Gambit",
    title: "The Center Offer",
    summary: "Offer a side pawn to win control of the whole middle of the board!",
    moves: ["d2d4", "d7d5", "c2c4", "e7e6", "b1c3", "g8f6"],
    notes: [
      "The Queen's Gambit sounds scary, but it's actually a super safe, clever pawn offer!",
      "1. d4 — Control the center with your d-pawn.",
      "1... d5 — Black stands firm in the center.",
      "2. c4 — The Queen's Gambit! You offer your c-pawn to distract Black's center pawn away.",
      "2... e6 — Black politely declines and reinforces d5.",
      "3. Nc3 — Add even more pressure to the center squares!",
      "3... Nf6 — Both players are developing harmoniously for a great middlegame battle."
    ]
  }
];

// Simple opening recognizer by UCI prefix
const OPENING_BOOK_NAMES = [
  { prefix: "e2e4 e7e5 g1f3 b8c6 f1c4", name: "Italian Game (C50)" },
  { prefix: "e2e4 e7e5 g1f3 b8c6 f1b5", name: "Ruy Lopez (C60)" },
  { prefix: "e2e4 e7e5 g1f3 b8c6 d2d4", name: "Scotch Game (C44)" },
  { prefix: "e2e4 e7e5 f2f4", name: "King's Gambit (C30)" },
  { prefix: "e2e4 c7c5", name: "Sicilian Defense (B20)" },
  { prefix: "e2e4 e7e6", name: "French Defense (C00)" },
  { prefix: "e2e4 c7c6", name: "Caro-Kann Defense (B10)" },
  { prefix: "d2d4 d7d5 c2c4", name: "Queen's Gambit (D06)" },
  { prefix: "d2d4 d7d5 c1f4", name: "London System (D02)" },
  { prefix: "e2e4 e7e5", name: "Open Game (C20)" },
  { prefix: "d2d4 d7d5", name: "Closed Game (D00)" },
  { prefix: "e2e4", name: "King's Pawn Opening" },
  { prefix: "d2d4", name: "Queen's Pawn Opening" }
];

// ==================== DEMO GAME REVIEW ====================
const DEMO_REVIEW_MOVES = [
  { uci: "e2e4", cls: "book", label: "📖 Book", evalPct: 52, bestUci: "e2e4", note: "Awesome start! Putting a pawn right in the center gives your pieces lots of room." },
  { uci: "e7e5", cls: "book", label: "📖 Book", evalPct: 51, bestUci: "e7e5", note: "Sunny grabs the center back." },
  { uci: "g1f3", cls: "book", label: "📖 Book", evalPct: 54, bestUci: "g1f3", note: "Great developing move—your knight enters the game AND attacks Black's pawn!" },
  { uci: "b8c6", cls: "book", label: "📖 Book", evalPct: 52, bestUci: "b8c6", note: "Sunny defends the e5 pawn with a knight." },
  { uci: "f1c4", cls: "book", label: "📖 Book", evalPct: 55, bestUci: "f1c4", note: "Welcome to the Italian Game! Your bishop aims right at the weak f7 square." },
  { uci: "g8f6", cls: "good", label: "✅ Good", evalPct: 54, bestUci: "f8c5", note: "Sunny develops the second knight and attacks your e4 pawn." },
  { uci: "f3g5", cls: "great", label: "❗ Great", evalPct: 62, bestUci: "f3g5", note: "Whoa! Both your knight AND bishop are teaming up on f7—that's the famous Fried Liver attack!" },
  { uci: "d7d5", cls: "best", label: "🌟 Best", evalPct: 58, bestUci: "d7d5", note: "Sunny blocks your bishop's diagonal." },
  { uci: "e4d5", cls: "best", label: "🌟 Best", evalPct: 61, bestUci: "e4d5", note: "Nice capture! Opening the board helps your attacking pieces." },
  { uci: "f6d5", cls: "inaccuracy", label: "🤔 Oops", evalPct: 76, bestUci: "c6a5", note: "Sunny recaptured with the knight—leaving f7 wide open for a super cool tactic!" },
  { uci: "g5f7", cls: "brilliant", label: "💎 Brilliant !!", evalPct: 86, bestUci: "g5f7", note: "BRILLIANT SACRIFICE!! You gave up your knight to pull Black's king out into the open—and your Queen is ready to pounce!" },
  { uci: "e8f7", cls: "best", label: "🌟 Best", evalPct: 85, bestUci: "e8f7", note: "Black's king has to capture the knight." },
  { uci: "d1f3", cls: "great", label: "❗ Great", evalPct: 92, bestUci: "d1f3", note: "Double attack!! Your Queen puts the King in CHECK while attacking the knight on d5 at the same time!" },
  { uci: "f7e6", cls: "good", label: "✅ Good", evalPct: 94, bestUci: "f7e6", note: "Black's king steps forward to guard the knight." },
  { uci: "b1c3", cls: "best", label: "🌟 Best", evalPct: 97, bestUci: "b1c3", note: "Bringing in another helper! Now three pieces are piling onto d5. Unstoppable attack!" }
];

// ==================== SVG CHESS PIECES ====================
function getPieceSVG(piece) {
  const isW = piece.color === "w";
  const fill = isW ? "#ffffff" : "#2e283b";
  const stroke = isW ? "#2e283b" : "#f8fafc";
  const accent = isW ? "#e2e8f0" : "#4b425e";

  const shapes = {
    p: `<circle cx="22.5" cy="14" r="5.5" fill="${fill}" stroke="${stroke}" stroke-width="2.1"/>
        <path d="M15 34 C15 26 18 22 22.5 22 C27 22 30 26 30 34 Z" fill="${fill}" stroke="${stroke}" stroke-width="2.1" stroke-linejoin="round"/>
        <rect x="11" y="34" width="23" height="5" rx="2.5" fill="${fill}" stroke="${stroke}" stroke-width="2.1"/>`,
    r: `<path d="M12 11 h5 v4 h3.5 v-4 h4 v4 h3.5 v-4 h5 v7 l-3 3 v13 h-15 v-13 l-3-3 z" fill="${fill}" stroke="${stroke}" stroke-width="2.1" stroke-linejoin="round"/>
        <rect x="10" y="34" width="25" height="5" rx="2.5" fill="${fill}" stroke="${stroke}" stroke-width="2.1"/>`,
    n: `<path d="M13 34 C13 24 17 20 19 18 C16 18 13 19 12 16 C12 13 17 9 23 9 C28 9 32 13 32 21 C32 26 31 30 32 34 Z" fill="${fill}" stroke="${stroke}" stroke-width="2.1" stroke-linejoin="round"/>
        <circle cx="19" cy="14" r="1.4" fill="${stroke}"/>
        <rect x="10" y="34" width="25" height="5" rx="2.5" fill="${fill}" stroke="${stroke}" stroke-width="2.1"/>`,
    b: `<circle cx="22.5" cy="9.5" r="2.6" fill="${fill}" stroke="${stroke}" stroke-width="2"/>
        <path d="M15 34 C15 24 16 14 22.5 12 C29 14 30 24 30 34 Z" fill="${fill}" stroke="${stroke}" stroke-width="2.1" stroke-linejoin="round"/>
        <path d="M19 20 L26 20 M22.5 16.5 L22.5 23.5" stroke="${stroke}" stroke-width="2" stroke-linecap="round"/>
        <rect x="10" y="34" width="25" height="5" rx="2.5" fill="${fill}" stroke="${stroke}" stroke-width="2.1"/>`,
    q: `<circle cx="10" cy="14" r="2.3" fill="${fill}" stroke="${stroke}" stroke-width="1.8"/>
        <circle cx="16.5" cy="10.5" r="2.3" fill="${fill}" stroke="${stroke}" stroke-width="1.8"/>
        <circle cx="22.5" cy="9" r="2.4" fill="${fill}" stroke="${stroke}" stroke-width="1.8"/>
        <circle cx="28.5" cy="10.5" r="2.3" fill="${fill}" stroke="${stroke}" stroke-width="1.8"/>
        <circle cx="35" cy="14" r="2.3" fill="${fill}" stroke="${stroke}" stroke-width="1.8"/>
        <path d="M11 16 L15 34 L30 34 L34 16 L28 24 L22.5 12 L17 24 Z" fill="${fill}" stroke="${stroke}" stroke-width="2.1" stroke-linejoin="round"/>
        <rect x="10" y="34" width="25" height="5" rx="2.5" fill="${fill}" stroke="${stroke}" stroke-width="2.1"/>`,
    k: `<path d="M22.5 6 V13 M19 9.5 H26" stroke="${stroke}" stroke-width="2.4" stroke-linecap="round"/>
        <path d="M14 34 C11 26 11 17 17 16 C20 15.5 21.5 18 22.5 19.5 C23.5 18 25 15.5 28 16 C34 17 34 26 31 34 Z" fill="${fill}" stroke="${stroke}" stroke-width="2.1" stroke-linejoin="round"/>
        <rect x="10" y="34" width="25" height="5" rx="2.5" fill="${fill}" stroke="${stroke}" stroke-width="2.1"/>
        <path d="M15 30 H30" stroke="${accent}" stroke-width="1.8"/>`
  };
  return `<svg class="piece-svg" viewBox="0 0 45 45" aria-hidden="true">${shapes[piece.type]}</svg>`;
}

// ==================== GLOBAL APP STATE ====================
const game = new SimpleChess();
let currentOpponent = CHARACTERS[0];
let selectedSq = -1;
let legalForSelected = [];
let hintMove = null;
let dynamicElo = 650;
let customLevel = 3;
let customStyle = "balanced";
let botThinking = false;

// Opening explorer state
let activeOpening = OPENINGS[0];
let openingStep = 0;

// Review state
let reviewRecords = [];
let reviewStep = 0;

// ==================== NAVIGATION ====================
function showScreen(id) {
  document.querySelectorAll(".screen").forEach(s => s.classList.remove("active"));
  const target = document.getElementById("screen-" + id);
  if (target) target.classList.add("active");
  document.querySelectorAll(".nav-btn").forEach(b => {
    b.classList.toggle("active", b.dataset.screen === id);
  });
  window.scrollTo({ top: 0, behavior: "smooth" });
}

// ==================== CHARACTER ROSTER ====================
function renderCharacterRoster() {
  const grid = document.getElementById("char-grid");
  grid.innerHTML = CHARACTERS.map(c => `
    <article class="char-card" onclick="startCharacterGame('${c.id}')">
      <div class="char-portrait-wrap">
        <img src="${c.img}" alt="${c.name}" />
        <span class="char-elo-pill">~${c.elo} Elo</span>
        <span class="char-stars-pill">${c.stars}</span>
      </div>
      <div class="char-body">
        <h3 class="char-name">${c.name}</h3>
        <div class="char-role">${c.role}</div>
        <p class="char-quote">"${c.quote}"</p>
        <div class="char-tags">
          ${c.tags.map(t => `<span class="tag">${t}</span>`).join("")}
        </div>
        <button class="btn btn-primary btn-sm" style="width:100%;">Play ${c.name} ♟️</button>
      </div>
    </article>
  `).join("");
}

// ==================== DYNAMIC SKILL ====================
function setDynamicStart(elo) {
  dynamicElo = elo;
  updateDynamicDisplays();
}

function updateDynamicDisplays() {
  const label = dynamicElo < 600 ? "Starter" : dynamicElo < 950 ? "Explorer" : dynamicElo < 1350 ? "Club Player" : "Star";
  document.getElementById("dyn-elo-label").textContent = `Level ${dynamicElo} (${label})`;
  const pct = Math.max(8, Math.min(98, ((dynamicElo - 300) / 1700) * 100));
  document.getElementById("dyn-meter-fill").style.width = pct + "%";
  document.getElementById("live-dyn-elo").textContent = dynamicElo;
  if (currentOpponent.isDynamic) {
    currentOpponent.elo = dynamicElo;
    document.getElementById("play-opp-badge").textContent = `Dynamic · ${dynamicElo} Elo`;
  }
}

function nudgeDynamic(delta) {
  dynamicElo = Math.max(350, Math.min(2000, dynamicElo + delta));
  updateDynamicDisplays();
  document.getElementById("live-dyn-note").textContent =
    delta > 0
      ? `Stepped up! Coach Leo is now playing at ~${dynamicElo} Elo.`
      : `Eased up! Coach Leo is now playing more gently at ~${dynamicElo} Elo.`;
  setSpeech(delta > 0 ? "Alright, turning up the challenge a notch! You've got this!" : "No problem! I'll slow down a little so we can practice together.");
}

function startDynamicGame() {
  currentOpponent = { ...COACH_LEO, elo: dynamicElo };
  startMatchUI();
}

// ==================== CUSTOM LEVEL PICKER ====================
function updateCustomLevel() {
  customLevel = parseInt(document.getElementById("level-slider").value, 10);
  const tier = CUSTOM_TIERS[customLevel - 1];
  document.getElementById("custom-tier-name").textContent = `Level ${tier.level} · ${tier.name}`;
  document.getElementById("custom-tier-desc").textContent = tier.desc;
  document.getElementById("custom-elo-pill").textContent = `~${tier.elo} Elo`;
  document.getElementById("custom-stars").textContent = "★".repeat(tier.level) + "☆".repeat(10 - tier.level);
}

function selectCustomStyle(style, el) {
  customStyle = style;
  document.querySelectorAll("#style-options .style-chip").forEach(c => c.classList.remove("selected"));
  el.classList.add("selected");
}

function startCustomGame() {
  const tier = CUSTOM_TIERS[customLevel - 1];
  const avatarMap = {
    balanced: "assets/characters/leo.jpg",
    tricky: "assets/characters/sunny.jpg",
    aggressive: "assets/characters/maya.jpg",
    solid: "assets/characters/barnaby.jpg"
  };
  currentOpponent = {
    id: "custom",
    name: `Level ${tier.level} ${tier.name}`,
    role: `Custom Bot (${customStyle})`,
    elo: tier.elo,
    style: customStyle,
    img: avatarMap[customStyle],
    badgeClass: "badge-coral",
    lines: {
      start: `Custom Match ready! Level ${tier.level} (~${tier.elo} Elo, ${customStyle} style). Your move!`,
      playerMove: ["Good move!", "Interesting plan!", "My turn!"],
      playerCapture: ["Nice capture!", "Good eye!"],
      botCapture: ["Captured!", "Watch your pieces!"],
      check: ["Check!", "Whoa, protecting the king!"],
      win: `You beat Level ${tier.level}! Ready to try Level ${Math.min(10, tier.level + 1)}? 🎉`
    }
  };
  startMatchUI();
}

function startCharacterGame(charId) {
  currentOpponent = CHARACTERS.find(c => c.id === charId) || CHARACTERS[0];
  startMatchUI();
}

// ==================== PLAYABLE BOARD ====================
function startMatchUI() {
  game.reset();
  selectedSq = -1;
  legalForSelected = [];
  hintMove = null;
  botThinking = false;

  document.getElementById("play-opp-img").src = currentOpponent.img;
  document.getElementById("play-opp-name").textContent = currentOpponent.name;
  const badge = document.getElementById("play-opp-badge");
  badge.className = "mode-badge " + (currentOpponent.badgeClass || "badge-blue");
  badge.textContent = currentOpponent.isDynamic
    ? `Dynamic · ${dynamicElo} Elo`
    : `${currentOpponent.elo} Elo · ${currentOpponent.style}`;

  document.getElementById("live-dynamic-bar").style.display = currentOpponent.isDynamic ? "block" : "none";
  if (currentOpponent.isDynamic) updateDynamicDisplays();

  const showProbs = document.getElementById("opt-probs").checked;
  document.getElementById("prob-card").style.display = showProbs ? "block" : "none";

  setSpeech(currentOpponent.lines.start);
  document.getElementById("hint-text").textContent = "Tip: Click a white piece to see where it can go, or tap Hint!";
  showScreen("play");
  renderPlayBoard();
  updateMoveRankings();
  updateMoveHistoryUI();
}

function resetCurrentGame() {
  startMatchUI();
}

function setSpeech(text) {
  const showChat = document.getElementById("opt-chat").checked;
  const el = document.getElementById("play-speech");
  el.style.display = showChat ? "block" : "none";
  el.textContent = `"${text}"`;
}

function pickRandom(arr) {
  return arr[Math.floor(Math.random() * arr.length)];
}

function renderBoardInto(containerId, overlayId, chessInstance, opts = {}) {
  const boardEl = document.getElementById(containerId);
  const lastMove = opts.lastMove || (chessInstance.history.length ? chessInstance.history[chessInstance.history.length - 1] : null);
  const inCheckKing = chessInstance.inCheck() ? chessInstance.findKing(chessInstance.turn) : -1;
  const showDots = opts.showDots !== false;
  const legalTargets = new Map((opts.legalMoves || []).map(m => [m.to, m]));

  let html = "";
  for (let i = 0; i < 64; i++) {
    const r = Math.floor(i / 8);
    const c = i % 8;
    const isLight = (r + c) % 2 === 0;
    const piece = chessInstance.board[i];
    const classes = ["square", isLight ? "light" : "dark"];
    if (lastMove && (lastMove.from === i || lastMove.to === i)) classes.push("last-move");
    if (opts.selectedSq === i) classes.push("selected");
    if (opts.hintMove && opts.hintMove.from === i) classes.push("hint-from");
    if (opts.hintMove && opts.hintMove.to === i) classes.push("hint-to");
    if (inCheckKing === i) classes.push("in-check");

    const legal = legalTargets.get(i);
    html += `<div class="${classes.join(" ")}" data-sq="${i}" ${opts.onClick ? `onclick="${opts.onClick}(${i})"` : ""}>`;
    if (c === 0) html += `<span class="coord-rank">${8 - r}</span>`;
    if (r === 7) html += `<span class="coord-file">${"abcdefgh"[c]}</span>`;
    if (piece) html += getPieceSVG(piece);
    if (showDots && legal) {
      html += piece ? `<div class="legal-capture"></div>` : `<div class="legal-dot"></div>`;
    }
    html += `</div>`;
  }
  boardEl.innerHTML = html;

  // Draw arrow(s) on overlay SVG
  const svg = document.getElementById(overlayId);
  if (!svg) return;
  const arrows = opts.arrows || [];
  if (arrows.length === 0) {
    svg.innerHTML = "";
    return;
  }
  svg.innerHTML = `
    <defs>
      <marker id="${overlayId}-ah-blue" markerWidth="6" markerHeight="6" refX="4.2" refY="3" orient="auto">
        <path d="M0,0 L6,3 L0,6 Z" fill="rgba(37,99,235,0.88)" />
      </marker>
      <marker id="${overlayId}-ah-green" markerWidth="6" markerHeight="6" refX="4.2" refY="3" orient="auto">
        <path d="M0,0 L6,3 L0,6 Z" fill="rgba(22,163,74,0.9)" />
      </marker>
      <marker id="${overlayId}-ah-coral" markerWidth="6" markerHeight="6" refX="4.2" refY="3" orient="auto">
        <path d="M0,0 L6,3 L0,6 Z" fill="rgba(249,115,22,0.9)" />
      </marker>
    </defs>
    ${arrows.map(a => {
      const x1 = (a.from % 8) * 100 + 50;
      const y1 = Math.floor(a.from / 8) * 100 + 50;
      const x2 = (a.to % 8) * 100 + 50;
      const y2 = Math.floor(a.to / 8) * 100 + 50;
      const dx = x2 - x1, dy = y2 - y1;
      const len = Math.hypot(dx, dy) || 1;
      const ex = x2 - (dx / len) * 20;
      const ey = y2 - (dy / len) * 20;
      const colorMap = {
        blue: "rgba(37,99,235,0.82)",
        green: "rgba(22,163,74,0.85)",
        coral: "rgba(249,115,22,0.85)"
      };
      const cName = a.color || "blue";
      return `<line x1="${x1}" y1="${y1}" x2="${ex}" y2="${ey}" stroke="${colorMap[cName]}" stroke-width="18" stroke-linecap="round" marker-end="url(#${overlayId}-ah-${cName})" />`;
    }).join("")}
  `;
}

function renderPlayBoard() {
  const showDots = document.getElementById("opt-dots").checked;
  const arrows = hintMove ? [{ from: hintMove.from, to: hintMove.to, color: "green" }] : [];
  renderBoardInto("play-board", "play-overlay", game, {
    selectedSq,
    legalMoves: legalForSelected,
    hintMove,
    showDots,
    arrows,
    onClick: "onPlaySquareClick"
  });
  updateOpeningBadge();
  updateStatusBanner();
}

function updateOpeningBadge() {
  const uciStr = game.history.map(h => h.uci).join(" ");
  let found = "Opening Play";
  if (game.history.length === 0) found = "Starting Position";
  else {
    for (const o of OPENING_BOOK_NAMES) {
      if (uciStr.startsWith(o.prefix)) {
        found = o.name;
        break;
      }
    }
  }
  document.getElementById("play-opening-pill").textContent = "📖 " + found;
}

function updateStatusBanner() {
  const status = game.gameStatus();
  const el = document.getElementById("play-status");
  if (status.over) {
    if (status.type === "checkmate") {
      const won = status.winner === "w";
      el.innerHTML = `<span>${won ? "🎉 Checkmate! You won!" : "Checkmate! Good game!"}</span><span>${won ? "🏆" : "🤝"}</span>`;
      if (won) {
        setSpeech(currentOpponent.lines.win);
        if (currentOpponent.isDynamic) {
          dynamicElo = Math.min(2000, dynamicElo + 65);
          updateDynamicDisplays();
        }
      }
    } else {
      el.innerHTML = `<span>🤝 Stalemate! It's a tie!</span><span>⭐</span>`;
    }
    return;
  }
  if (botThinking) {
    el.innerHTML = `<span>${currentOpponent.name} is thinking...</span><span>💭</span>`;
  } else {
    const chk = game.inCheck() ? " — Your King is in Check! 🛡️" : "";
    el.innerHTML = `<span>Your turn! (White)${chk}</span><span>⚪</span>`;
  }
}

function onPlaySquareClick(sq) {
  if (botThinking || game.turn !== "w" || game.gameStatus().over) return;

  // If clicking a legal target of selected square -> move!
  const chosen = legalForSelected.find(m => m.to === sq);
  if (selectedSq !== -1 && chosen) {
    const rec = game.makeMove(selectedSq, sq);
    selectedSq = -1;
    legalForSelected = [];
    hintMove = null;
    document.getElementById("hint-text").textContent = `You played ${rec.san}!`;

    // Dynamic gentle bump if player makes a nice capture or check
    if (currentOpponent.isDynamic && (rec.capture || rec.san.includes("+"))) {
      dynamicElo = Math.min(2000, dynamicElo + 15);
      updateDynamicDisplays();
      document.getElementById("live-dyn-note").textContent = `Sharp move (${rec.san})! Coach Leo stepped up slightly to ${dynamicElo} Elo.`;
    }

    if (rec.san.includes("+")) setSpeech(pickRandom(currentOpponent.lines.check));
    else if (rec.capture) setSpeech(pickRandom(currentOpponent.lines.playerCapture));
    else setSpeech(pickRandom(currentOpponent.lines.playerMove));

    renderPlayBoard();
    updateMoveHistoryUI();

    if (!game.gameStatus().over) {
      botThinking = true;
      updateStatusBanner();
      setTimeout(doBotMove, 520);
    }
    return;
  }

  // Otherwise select a white piece
  const p = game.board[sq];
  if (p && p.color === "w") {
    selectedSq = sq;
    legalForSelected = game.legalMoves("w").filter(m => m.from === sq);
  } else {
    selectedSq = -1;
    legalForSelected = [];
  }
  renderPlayBoard();
}

function doBotMove() {
  const picked = game.pickBotMove(currentOpponent.elo, currentOpponent.style);
  botThinking = false;
  if (!picked) {
    renderPlayBoard();
    return;
  }
  const rec = game.makeMove(picked.move.from, picked.move.to);
  if (rec && rec.capture) {
    setSpeech(pickRandom(currentOpponent.lines.botCapture));
    if (currentOpponent.isDynamic) {
      dynamicElo = Math.max(350, dynamicElo - 20);
      updateDynamicDisplays();
      document.getElementById("live-dyn-note").textContent = `Coach Leo eased back slightly to ${dynamicElo} Elo to keep the game fun!`;
    }
  }
  renderPlayBoard();
  updateMoveHistoryUI();
  updateMoveRankings();
}

function undoTurn() {
  if (!document.getElementById("opt-undo").checked) {
    document.getElementById("hint-text").textContent = "Takebacks are currently turned off in Settings.";
    return;
  }
  if (botThinking || game.history.length === 0) return;
  // Undo back to player's turn
  if (game.turn === "w" && game.history.length >= 2) {
    game.undo();
    game.undo();
  } else {
    game.undo();
  }
  selectedSq = -1;
  legalForSelected = [];
  hintMove = null;
  setSpeech("No problem! Trying a different idea is the best way to learn!");
  renderPlayBoard();
  updateMoveHistoryUI();
  updateMoveRankings();
}

function showHint() {
  if (botThinking || game.turn !== "w" || game.gameStatus().over) return;
  const ranked = game.rankMoves(2, "balanced");
  if (ranked.length === 0) return;
  const top = ranked[0];
  hintMove = { from: top.move.from, to: top.move.to };
  let reason = "keeps your pieces active and safe!";
  if (top.move.castle) reason = "tucks your King away in a safe castle!";
  else if (top.move.capture) reason = "wins material with a strong capture!";
  else if (top.san.includes("+")) reason = "puts the enemy King in check!";
  document.getElementById("hint-text").innerHTML = `💡 <strong>Try ${top.san}</strong> — it ${reason}`;
  renderPlayBoard();
}

function highlightRankedMove(from, to, san) {
  hintMove = { from, to };
  document.getElementById("hint-text").innerHTML = `Previewing <strong>${san}</strong> on the board.`;
  renderPlayBoard();
}

function updateMoveRankings() {
  const listEl = document.getElementById("prob-list");
  if (game.turn !== "w" || game.gameStatus().over) {
    listEl.innerHTML = `<div style="font-size:0.84rem; color:var(--text-muted);">Waiting for your turn...</div>`;
    return;
  }
  const ranked = game.rankMoves(1, "balanced").slice(0, 4);
  listEl.innerHTML = ranked.map((r, i) => `
    <div class="prob-row" onclick="highlightRankedMove(${r.move.from}, ${r.move.to}, '${r.san}')">
      <div class="prob-head">
        <span>#${i + 1} ${r.san}</span>
        <span style="color:var(--teal-dark);">${r.cp >= 0 ? "+" : ""}${(r.cp / 100).toFixed(1)}</span>
      </div>
      <div class="prob-bars">
        <div>
          Engine Best: <strong>${r.engineProb}%</strong>
          <div class="bar-track"><div class="bar-engine" style="width:${Math.max(6, r.engineProb)}%"></div></div>
        </div>
        <div>
          Likely Human: <strong>${r.humanProb}%</strong>
          <div class="bar-track"><div class="bar-human" style="width:${Math.max(6, r.humanProb)}%"></div></div>
        </div>
      </div>
    </div>
  `).join("");
}

function updateMoveHistoryUI() {
  const el = document.getElementById("move-list");
  if (game.history.length === 0) {
    el.innerHTML = `<span class="move-num">—</span><span>No moves yet</span><span></span>`;
    return;
  }
  let html = "";
  for (let i = 0; i < game.history.length; i += 2) {
    const num = Math.floor(i / 2) + 1;
    const w = game.history[i]?.san || "";
    const b = game.history[i + 1]?.san || "";
    html += `<span class="move-num">${num}.</span><span>${w}</span><span>${b}</span>`;
  }
  el.innerHTML = html;
  el.scrollTop = el.scrollHeight;
}

function setBoardTheme(cls, btn) {
  document.body.classList.remove("theme-wood", "theme-space", "theme-castle");
  if (cls) document.body.classList.add(cls);
  document.querySelectorAll(".theme-dot").forEach(d => d.classList.remove("active"));
  if (btn) btn.classList.add("active");
}

// ==================== OPENING EXPLORER ====================
function renderOpeningList() {
  const el = document.getElementById("opening-list");
  el.innerHTML = OPENINGS.map(o => `
    <button class="opening-item ${o.id === activeOpening.id ? "active" : ""}" onclick="selectOpening('${o.id}')">
      <span class="mode-badge badge-teal">${o.eco}</span>
      <div style="font-size:1.02rem; font-weight:800; margin:4px 0 2px;">${o.title}</div>
      <div style="font-size:0.82rem; color:var(--text-muted);">${o.summary}</div>
    </button>
  `).join("");
}

function selectOpening(id) {
  activeOpening = OPENINGS.find(o => o.id === id) || OPENINGS[0];
  openingStep = 0;
  renderOpeningList();
  renderOpeningBoard();
}

function stepOpening(step) {
  openingStep = Math.max(0, Math.min(activeOpening.moves.length, step));
  renderOpeningBoard();
}

function renderOpeningBoard() {
  const sim = new SimpleChess();
  let last = null;
  const sans = [];
  for (let i = 0; i < activeOpening.moves.length; i++) {
    const rec = sim.makeMoveUCI(activeOpening.moves[i]);
    sans.push(rec ? rec.san : activeOpening.moves[i]);
  }

  // Re-simulate only up to openingStep
  sim.reset();
  for (let i = 0; i < openingStep; i++) {
    last = sim.makeMoveUCI(activeOpening.moves[i]);
  }

  // Show arrow for the NEXT recommended move (or last move if finished)
  const arrows = [];
  if (openingStep < activeOpening.moves.length) {
    const nextUci = activeOpening.moves[openingStep];
    arrows.push({ from: sim.sqToIdx(nextUci.slice(0, 2)), to: sim.sqToIdx(nextUci.slice(2, 4)), color: "blue" });
  }

  renderBoardInto("opening-board", "opening-overlay", sim, { lastMove: last, showDots: false, arrows });
  document.getElementById("op-eco").textContent = activeOpening.eco;
  document.getElementById("op-title").textContent = activeOpening.title;
  document.getElementById("op-summary").textContent = activeOpening.summary;
  document.getElementById("op-step-badge").textContent = `Move ${openingStep} / ${activeOpening.moves.length}`;
  document.getElementById("op-coach-note").textContent = activeOpening.notes[openingStep] || "";

  document.getElementById("op-moves-pills").innerHTML = sans.map((s, idx) => `
    <button class="btn btn-sm ${idx + 1 === openingStep ? "btn-teal" : "btn-soft"}" onclick="stepOpening(${idx + 1})">
      ${idx % 2 === 0 ? (Math.floor(idx / 2) + 1) + ". " : ""}${s}
    </button>
  `).join("");
}

function practiceCurrentOpening() {
  startDynamicGame();
  setSpeech(`Let's practice "${activeOpening.title}"! Try starting with ${activeOpening.moves[0].slice(0,2)} to ${activeOpening.moves[0].slice(2,4)}!`);
}

// ==================== POST-GAME REVIEW ====================
function loadDemoReview() {
  const sim = new SimpleChess();
  reviewRecords = DEMO_REVIEW_MOVES.map((m, idx) => {
    const rec = sim.makeMoveUCI(m.uci);
    return {
      ply: idx + 1,
      san: rec ? rec.san : m.uci,
      from: rec.from,
      to: rec.to,
      bestFrom: sim.sqToIdx(m.bestUci.slice(0, 2)),
      bestTo: sim.sqToIdx(m.bestUci.slice(2, 4)),
      cls: m.cls,
      label: m.label,
      evalPct: m.evalPct,
      note: m.note,
      snapshot: sim.cloneState()
    };
  });
  reviewStep = 11; // Jump right onto the Brilliant move so user immediately sees it!
  renderReviewSummary(88, "Awesome Game! ⭐⭐⭐⭐⭐", "You played the Italian Game and found a Brilliant Knight sacrifice!");
  renderReviewAll();
}

function openDemoReview() {
  loadDemoReview();
  showScreen("review");
}

function reviewCurrentGame() {
  if (game.history.length < 2) {
    loadDemoReview();
    showScreen("review");
    return;
  }
  // Build lightweight review from played moves
  const sim = new SimpleChess();
  reviewRecords = [];
  let accTotal = 0;
  let whiteMoves = 0;

  for (let i = 0; i < game.history.length; i++) {
    const h = game.history[i];
    const ranked = sim.rankMoves(1, "balanced");
    const best = ranked[0];
    const playedRank = ranked.find(r => r.uci === h.uci) || best;
    const loss = best ? Math.max(0, best.cp - playedRank.cp) : 0;

    let cls = "best", label = "🌟 Best", note = "Spot-on move! You found one of the strongest ideas on the board.";
    if (i < 4 && loss <= 40) {
      cls = "book"; label = "📖 Book"; note = "Great opening move—developing smoothly in the opening!";
    } else if (loss <= 25) {
      cls = "best"; label = "🌟 Best"; note = "Super strong! You kept your position rock solid.";
    } else if (loss <= 85) {
      cls = "good"; label = "✅ Good"; note = "Nice, sensible move! Keeps you right in the game.";
    } else if (loss <= 180) {
      cls = "inaccuracy"; label = "🤔 Oops"; note = `Not bad, though ${best.san} was a little stronger!`;
    } else if (loss <= 350) {
      cls = "mistake"; label = "😅 Mistake"; note = `Careful! ${best.san} would have protected your pieces better.`;
    } else {
      cls = "blunder"; label = "💥 Big Oops"; note = `Whoa—watch out for loose pieces! Try ${best.san} next time.`;
    }

    if (i % 2 === 0) {
      whiteMoves++;
      accTotal += Math.max(25, Math.min(100, Math.round(100 - loss * 0.14)));
    }

    const rec = sim.makeMove(h.from, h.to);
    const ev = sim.evaluate("balanced");
    const evalPct = Math.max(5, Math.min(95, Math.round(50 + 50 * (2 / (1 + Math.exp(-0.00368 * ev)) - 1))));
    reviewRecords.push({
      ply: i + 1,
      san: rec.san,
      from: rec.from,
      to: rec.to,
      bestFrom: best ? best.move.from : rec.from,
      bestTo: best ? best.move.to : rec.to,
      cls,
      label,
      evalPct,
      note,
      snapshot: sim.cloneState()
    });
  }

  const acc = whiteMoves ? Math.round(accTotal / whiteMoves) : 85;
  const stars = acc >= 85 ? "⭐⭐⭐⭐⭐" : acc >= 70 ? "⭐⭐⭐⭐☆" : "⭐⭐⭐☆☆";
  renderReviewSummary(acc, `Great Effort! ${stars}`, `Reviewed ${reviewRecords.length} moves from your match against ${currentOpponent.name}!`);
  reviewStep = reviewRecords.length;
  renderReviewAll();
  showScreen("review");
}

function renderReviewSummary(acc, headline, sub) {
  document.getElementById("rev-acc-num").textContent = acc + "%";
  document.getElementById("rev-ring").style.setProperty("--acc-deg", Math.round((acc / 100) * 360) + "deg");
  document.getElementById("rev-headline").textContent = headline;
  document.getElementById("rev-sub").textContent = sub;

  const counts = {};
  for (const r of reviewRecords) counts[r.cls] = (counts[r.cls] || 0) + 1;
  const order = [
    ["brilliant", "💎 Brilliant"],
    ["great", "❗ Great"],
    ["best", "🌟 Best"],
    ["book", "📖 Book"],
    ["good", "✅ Good"],
    ["inaccuracy", "🤔 Oops"],
    ["mistake", "😅 Mistake"],
    ["blunder", "💥 Big Oops"]
  ];
  document.getElementById("rev-counts").innerHTML = order
    .filter(([k]) => counts[k])
    .map(([k, label]) => `<span class="cls-badge cls-${k}">${label}: ${counts[k]}</span>`)
    .join("");
}

function selectReviewStep(step) {
  reviewStep = Math.max(1, Math.min(reviewRecords.length, step));
  renderReviewAll();
}

function renderReviewAll() {
  if (reviewRecords.length === 0) return;
  const item = reviewRecords[reviewStep - 1];
  const sim = new SimpleChess();
  sim.restoreState(item.snapshot);

  const arrows = [{ from: item.from, to: item.to, color: item.cls === "blunder" || item.cls === "mistake" ? "coral" : "green" }];
  if (item.bestFrom !== item.from || item.bestTo !== item.to) {
    arrows.push({ from: item.bestFrom, to: item.bestTo, color: "blue" });
  }

  renderBoardInto("review-board", "review-overlay", sim, {
    lastMove: { from: item.from, to: item.to },
    showDots: false,
    arrows
  });

  document.getElementById("rev-step-label").textContent = `Move ${reviewStep} / ${reviewRecords.length}`;
  const moveNum = Math.floor((item.ply - 1) / 2) + 1;
  const side = item.ply % 2 === 1 ? "White" : "Black";
  document.getElementById("rev-move-title").textContent = `Move ${moveNum} (${side}): ${item.san}`;
  const badge = document.getElementById("rev-move-badge");
  badge.className = "cls-badge cls-" + item.cls;
  badge.textContent = item.label;
  document.getElementById("rev-coach-note").textContent = item.note;

  // Graph
  const svg = document.getElementById("rev-graph");
  const pts = reviewRecords.map((r, i) => {
    const x = reviewRecords.length === 1 ? 200 : (i / (reviewRecords.length - 1)) * 380 + 10;
    const y = 86 - (r.evalPct / 100) * 76;
    return { x, y, i };
  });
  const poly = pts.map(p => `${p.x},${p.y}`).join(" ");
  const area = `10,86 ${poly} ${pts[pts.length - 1].x},86`;
  const cur = pts[reviewStep - 1];
  svg.innerHTML = `
    <line x1="0" y1="48" x2="400" y2="48" stroke="#cbd5e1" stroke-dasharray="4 4" stroke-width="1.5"/>
    <polygon points="${area}" fill="rgba(20, 184, 166, 0.22)"/>
    <polyline points="${poly}" fill="none" stroke="#0d9488" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"/>
    <circle cx="${cur.x}" cy="${cur.y}" r="6" fill="#2563eb" stroke="#ffffff" stroke-width="2.5"/>
  `;

  // List
  document.getElementById("rev-move-list").innerHTML = reviewRecords.map((r, idx) => {
    const mn = Math.floor(idx / 2) + 1;
    const prefix = idx % 2 === 0 ? `${mn}. ` : `${mn}... `;
    return `
      <div class="review-move-row ${idx + 1 === reviewStep ? "active" : ""}" onclick="selectReviewStep(${idx + 1})">
        <span>${prefix}${r.san}</span>
        <span class="cls-badge cls-${r.cls}">${r.label}</span>
      </div>
    `;
  }).join("");
}

// ==================== INIT ====================
renderCharacterRoster();
updateDynamicDisplays();
updateCustomLevel();
renderOpeningList();
renderOpeningBoard();
loadDemoReview();
renderPlayBoard();
updateMoveRankings();
