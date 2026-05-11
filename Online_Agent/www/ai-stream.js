// ═══════════════════════════════════════════════════════════════
//  TTM_TAM Online — Streaming UI animasiyaları
// ═══════════════════════════════════════════════════════════════

document.addEventListener('DOMContentLoaded', function() {
  console.log('[TTM_TAM Online] AI stream module loaded');
});

// Markdown renderer fallback
function renderMarkdown(text, target) {
  const el = document.querySelector(target);
  if (el && window.marked) {
    el.innerHTML = marked.parse(text);
  }
}

// Smooth scroll cavab kartına
function scrollToResponse() {
  const el = document.querySelector('.ai-response');
  if (el) {
    el.scrollIntoView({ behavior: 'smooth', block: 'start' });
  }
}
