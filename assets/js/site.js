// The site's one script (theme plan): the theme switch, Copy buttons,
// the "On this page" box, search and the API filter.
// Every page reads without it; the controls it drives start hidden.
(function () {
  "use strict";
  var root = document.documentElement;
  var systemDark = window.matchMedia("(prefers-color-scheme: dark)");

  // The key is prefixed: the origin is shared with WordPress (#5).
  function store(theme) {
    try {
      localStorage.setItem("vg-theme", theme);
    } catch (e) { /* private browsing */ }
  }

  // Safari 13 and older have only addListener on a MediaQueryList.
  function onChange(query, handler) {
    if (query.addEventListener) query.addEventListener("change", handler);
    else if (query.addListener) query.addListener(handler);
  }

  // One polite live region, so a Copy's result is read out.
  var status = null;
  function announce(text) {
    if (!status) {
      status = document.createElement("div");
      status.className = "visually-hidden";
      status.setAttribute("aria-live", "polite");
      document.body.appendChild(status);
    }
    status.textContent = "";
    setTimeout(function () { status.textContent = text; }, 50);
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
    onChange(systemDark, label);
    label();
    button.hidden = false;
  }

  // A Copy button on each code block, where the clipboard is available.
  // The home page's loop is illustration and a step's output is not
  // typed, so they get none.
  function copyButtons() {
    if (!navigator.clipboard) return;
    document.querySelectorAll("main pre").forEach(function (pre) {
      if (pre.closest(".loop, .output")) return;
      var box = document.createElement("div");
      box.className = "codeblock";
      pre.parentNode.insertBefore(box, pre);
      box.appendChild(pre);
      var button = document.createElement("button");
      button.type = "button";
      button.className = "copy";
      button.textContent = "Copy";
      function show(text) {
        button.textContent = text;
        announce(text);
        setTimeout(function () { button.textContent = "Copy"; }, 1500);
      }
      button.addEventListener("click", function () {
        navigator.clipboard.writeText(pre.textContent).then(function () {
          show("Copied");
        }, function () {
          show("Copy failed");
        });
      });
      box.insertBefore(button, pre);
    });
  }

  // "On this page": the article's top two heading levels that have ids,
  // in the margin box and, for narrow screens, in a collapsed list under
  // the title (CSS shows one).  Fewer than two such headings, neither.
  function contents() {
    var box = document.querySelector("[data-toc]");
    var inline = document.querySelector("[data-toc-inline]");
    var article = document.querySelector(".docs article");
    if (!box || !article) return;
    var found = article.querySelectorAll("h2[id], h3[id], h4[id]");
    var top = 9;
    found.forEach(function (h) { top = Math.min(top, level(h)); });
    var heads = Array.prototype.filter.call(found, function (h) {
      return level(h) <= top + 1;
    });
    if (heads.length < 2) return;
    function links(into) {
      heads.forEach(function (h) {
        var a = document.createElement("a");
        a.href = "#" + h.id;
        a.textContent = h.textContent;
        if (level(h) > top) a.className = "sub";
        into.appendChild(a);
      });
    }
    var title = document.createElement("h2");
    title.textContent = "On this page";
    box.appendChild(title);
    links(box);
    box.hidden = false;
    if (inline) {
      var details = document.createElement("details");
      var summary = document.createElement("summary");
      summary.textContent = "On this page";
      details.appendChild(summary);
      links(details);
      inline.appendChild(details);
      inline.hidden = false;
    }
  }

  function level(heading) { return Number(heading.tagName.charAt(1)); }

  // Search over index.json, fetched on the first focus of the field.
  // Pages whose title has every word come first; at most 8 results; a
  // query under 2 characters shows nothing.
  function search() {
    var box = document.querySelector("[data-search]");
    if (!box || !window.fetch) return;
    var input = box.querySelector("input");
    var list = box.querySelector("[role=listbox]");
    var pages = null;
    var loading = null;
    var shown = [];
    var active = -1;

    function load() {
      if (!loading) {
        loading = fetch(box.dataset.search)
          .then(function (response) { return response.json(); })
          .then(function (data) { pages = data; update(); })
          .catch(function () { loading = null; });
      }
    }

    function results(query) {
      var words = query.toLowerCase().split(/\s+/).filter(Boolean);
      var inTitle = [];
      var inText = [];
      pages.forEach(function (page) {
        var title = page.title.toLowerCase();
        var all = title + " " + (page.text || "").toLowerCase();
        function has(text) {
          return words.every(function (w) { return text.indexOf(w) >= 0; });
        }
        if (has(title)) inTitle.push(page);
        else if (has(all)) inText.push(page);
      });
      return inTitle.concat(inText).slice(0, 8);
    }

    function close() {
      list.hidden = true;
      input.setAttribute("aria-expanded", "false");
      input.removeAttribute("aria-activedescendant");
      active = -1;
    }

    function mark() {
      Array.prototype.forEach.call(list.children, function (li, i) {
        li.setAttribute("aria-selected", i === active ? "true" : "false");
      });
      if (active >= 0) {
        input.setAttribute("aria-activedescendant", "search-result-" + active);
      } else {
        input.removeAttribute("aria-activedescendant");
      }
    }

    function update() {
      var query = input.value.trim();
      list.innerHTML = "";
      shown = [];
      if (query.length < 2 || !pages) { close(); return; }
      shown = results(query);
      if (!shown.length) {
        var none = document.createElement("li");
        none.className = "none";
        none.setAttribute("role", "option");
        none.setAttribute("aria-disabled", "true");
        none.textContent = "No title, heading or page opening has \u201c" +
          query + "\u201d. Try fewer or shorter words.";
        list.appendChild(none);
      }
      shown.forEach(function (page, i) {
        var li = document.createElement("li");
        li.id = "search-result-" + i;
        li.setAttribute("role", "option");
        var a = document.createElement("a");
        a.href = page.url;
        a.tabIndex = -1;
        a.textContent = page.title;
        var where = document.createElement("span");
        where.className = "where";
        where.textContent = page.section;
        a.appendChild(where);
        li.appendChild(a);
        list.appendChild(li);
      });
      list.hidden = false;
      input.setAttribute("aria-expanded", "true");
      active = -1;
      mark();
    }

    input.addEventListener("focus", function () {
      if (pages) update(); else load();
    });
    input.addEventListener("input", function () {
      if (pages) update(); else load();
    });
    input.addEventListener("keydown", function (event) {
      var n = shown.length;
      if (event.key === "ArrowDown" || event.key === "ArrowUp") {
        if (list.hidden || !n) return;
        event.preventDefault();
        if (event.key === "ArrowDown") active = (active + 1) % n;
        else active = active <= 0 ? n - 1 : active - 1;
        mark();
      } else if (event.key === "Enter") {
        if (list.hidden || !n) return;
        event.preventDefault();
        window.location.href = shown[Math.max(active, 0)].url;
      } else if (event.key === "Escape") {
        if (!list.hidden) close(); else input.value = "";
      }
    });
    document.addEventListener("click", function (event) {
      if (!box.contains(event.target)) close();
    });
    // Tab away closes the list.  A click on a result may blur the field
    // with no new focus (Safari), so only a known target outside counts.
    box.addEventListener("focusout", function (event) {
      if (event.relatedTarget && !box.contains(event.relatedTarget)) close();
    });
    box.hidden = false;
  }

  // An API package's filter: an entry is an h3 and what follows it up to
  // the next; those whose name lacks the text are hidden.
  function filter() {
    var input = document.querySelector("[data-filter]");
    var article = input && input.closest("article");
    if (!article) return;
    var entries = [];
    var entry = null;
    Array.prototype.forEach.call(article.children, function (el) {
      if (el.tagName === "H3") {
        entry = { name: el.textContent.toLowerCase(), parts: [el] };
        entries.push(entry);
      } else if (entry && !el.matches(".source, .prevnext")) {
        entry.parts.push(el);
      }
    });
    var none = document.createElement("p");
    none.className = "none";
    none.hidden = true;
    input.parentNode.insertBefore(none, input.nextSibling);
    input.addEventListener("input", function () {
      var query = input.value.trim().toLowerCase();
      var left = 0;
      entries.forEach(function (e) {
        var hide = query !== "" && e.name.indexOf(query) < 0;
        if (!hide) left += 1;
        e.parts.forEach(function (el) { el.hidden = hide; });
      });
      none.textContent = "No symbol in this package has \u201c" + query +
        "\u201d in its name.";
      none.hidden = left > 0;
    });
    input.hidden = false;
  }

  themeSwitch();
  copyButtons();
  contents();
  search();
  filter();
})();
