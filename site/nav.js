// The names of the pages. Without this file they stay at the top of the page.
const top = document.querySelector('.top'), menu = document.getElementById('menu')
let at = scrollY

function look() {
  const y = scrollY, is = top.classList
  if (y <= 10) is.remove('fly', 'away')
  else if (!is.contains('fly')) {
    // It has scrolled out of sight by itself. From there on it flies, and nobody sees the change.
    if (y > 90) is.add('fly', 'away')
  } else if (Math.abs(y - at) < 5) return
  else is.toggle('away', y > at)
  at = y
}
addEventListener('scroll', look, { passive: true })
look()

// A link to a place on this page leaves the menu open.
menu.addEventListener('click', e => { if (e.target.closest('a') && menu.matches(':popover-open')) menu.hidePopover() })
matchMedia('(min-width: 48rem)').addEventListener('change', () => { if (menu.matches(':popover-open')) menu.hidePopover() })
