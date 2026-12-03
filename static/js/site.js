// The site's one script (theme plan): the theme switch and Copy buttons.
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

  // A Copy button on each code block, where the clipboard is available.
  // The home page's loop is illustration, so it gets none.
  function copyButtons() {
    if (!navigator.clipboard) return;
    document.querySelectorAll("main pre").forEach(function (pre) {
      if (pre.closest(".loop")) return;
      var box = document.createElement("div");
      box.className = "codeblock";
      pre.parentNode.insertBefore(box, pre);
      box.appendChild(pre);
      var button = document.createElement("button");
      button.type = "button";
      button.className = "copy";
      button.textContent = "Copy";
      button.addEventListener("click", function () {
        navigator.clipboard.writeText(pre.textContent).then(function () {
          button.textContent = "Copied";
          setTimeout(function () { button.textContent = "Copy"; }, 1500);
        });
      });
      box.insertBefore(button, pre);
    });
  }

  themeSwitch();
  copyButtons();
})();
