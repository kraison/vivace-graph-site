// The site's one script (theme plan, Task 1 on): the theme switch.
// Every page reads without it; the controls it drives start hidden.
(function () {
  "use strict";
  var root = document.documentElement;
  var systemDark = window.matchMedia("(prefers-color-scheme: dark)");

  function store(theme) {
    try { localStorage.setItem("theme", theme); } catch (e) { /* private */ }
  }

  // The theme in force: a stored choice, else the system's.
  function theme() {
    return root.dataset.theme || (systemDark.matches ? "dark" : "light");
  }

  function themeSwitch() {
    var button = document.querySelector("[data-theme-switch]");
    if (!button) return;
    function label() {
      var other = theme() === "dark" ? "light" : "dark";
      button.textContent = other === "dark" ? "Dark" : "Light";
      button.setAttribute("aria-label", "Use the " + other + " theme");
    }
    button.addEventListener("click", function () {
      var next = theme() === "dark" ? "light" : "dark";
      root.dataset.theme = next;
      store(next);
      label();
    });
    systemDark.addEventListener("change", label);
    label();
    button.hidden = false;
  }

  themeSwitch();
})();
