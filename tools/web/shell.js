// The browser handheld around love.js (make web): sizes the screen to a
// whole multiple of the game's 213x160 so pixels stay crisp (stretched to
// the width on upright phones, where only 1x would fit), labels the
// buttons with their keys, lights them on key presses and turns taps on
// them into the same key events. Loaded before player.js.
(function () {
  "use strict";

  var VW = 213;
  var VH = 160;
  var MAX_SCALE = 4;

  // LÖVE key names (src/core/buttons.lua) as DOM keyboard events and labels.
  var KEYS = {
    up: { key: "ArrowUp", code: "ArrowUp", keyCode: 38, label: "↑" },
    down: { key: "ArrowDown", code: "ArrowDown", keyCode: 40, label: "↓" },
    left: { key: "ArrowLeft", code: "ArrowLeft", keyCode: 37, label: "←" },
    right: { key: "ArrowRight", code: "ArrowRight", keyCode: 39, label: "→" },
    w: { key: "w", code: "KeyW", keyCode: 87, label: "W" },
    a: { key: "a", code: "KeyA", keyCode: 65, label: "A" },
    s: { key: "s", code: "KeyS", keyCode: 83, label: "S" },
    d: { key: "d", code: "KeyD", keyCode: 68, label: "D" },
    x: { key: "x", code: "KeyX", keyCode: 88, label: "X" },
    z: { key: "z", code: "KeyZ", keyCode: 90, label: "Z" },
    c: { key: "c", code: "KeyC", keyCode: 67, label: "C" },
    v: { key: "v", code: "KeyV", keyCode: 86, label: "V" },
    space: { key: " ", code: "Space", keyCode: 32, label: "Space" },
    backspace: { key: "Backspace", code: "Backspace", keyCode: 8, label: "Backspace" },
    return: { key: "Enter", code: "Enter", keyCode: 13, label: "Enter" },
    escape: { key: "Escape", code: "Escape", keyCode: 27, label: "Esc" },
    lshift: { key: "Shift", code: "ShiftLeft", keyCode: 16, location: 1, label: "Left Shift" },
    rshift: { key: "Shift", code: "ShiftRight", keyCode: 16, location: 2, label: "Right Shift" },
  };
  var BUTTON_NAMES = {
    up: "Up", down: "Down", left: "Left", right: "Right",
    a: "A", b: "B", x: "X", y: "Y", start: "Start", select: "Select",
  };
  var DPAD = ["up", "down", "left", "right"];

  var controls = null;
  var byCode = {};
  var held = {};

  // The sound may only start after a gesture: keep love.js's AudioContext
  // and resume it on the first key or tap, unless the sound is muted.
  // Muting suspends the context, so it works for any game.
  var contexts = [];
  var muted = false;
  ["AudioContext", "webkitAudioContext"].forEach(function (name) {
    var Original = window[name];
    if (!Original) {
      return;
    }
    var Tracked = function () {
      var ctx = new (Function.prototype.bind.apply(Original, [null].concat([].slice.call(arguments))))();
      contexts.push(ctx);
      // love.js resumes its context on every key or tap; muted, it stays off.
      ctx.addEventListener("statechange", function () {
        if (muted && ctx.state === "running") {
          ctx.suspend();
        }
      });
      if (muted) {
        ctx.suspend();
      }
      return ctx;
    };
    Tracked.prototype = Original.prototype;
    window[name] = Tracked;
  });
  function unlockAudio() {
    if (muted) {
      return;
    }
    contexts.forEach(function (ctx) {
      if (ctx.state === "suspended") {
        ctx.resume();
      }
    });
  }

  function bindSound() {
    var button = document.querySelector("[data-sound]");
    function toggle() {
      muted = !muted;
      button.setAttribute("aria-pressed", String(muted));
      contexts.forEach(function (ctx) {
        if (muted) {
          ctx.suspend();
        } else {
          ctx.resume();
        }
      });
    }
    button.addEventListener("click", function (e) {
      // Keyboard presses are handled below (love.js swallows their click).
      if (e.detail === 0) {
        return;
      }
      toggle();
      // The focus goes back to the game, else Space (a key for A) would
      // toggle the sound again.
      button.blur();
    });
    // Enter and Space on the focused button toggle it; the game must not
    // see them as Start or A.
    ["keydown", "keyup"].forEach(function (type) {
      button.addEventListener(type, function (e) {
        if (e.key === "Enter" || e.key === " ") {
          e.preventDefault();
          e.stopPropagation();
          if (type === "keydown" && !e.repeat) {
            toggle();
          }
        }
      });
    });
  }
  window.addEventListener("pointerdown", unlockAudio, true);
  window.addEventListener("keydown", unlockAudio, true);

  function $(selector) {
    return document.querySelector(selector);
  }

  function $$(selector) {
    return Array.prototype.slice.call(document.querySelectorAll(selector));
  }

  // Screen size: the largest whole scale that fits (--k). love.js sizes its
  // drawing buffer to the canvas on every window resize; this handler is
  // registered first, so love.js measures the new size. Below 2x (phones)
  // whole steps leave most of the width empty, so the screen is stretched
  // to the fractional fit (--fit) in CSS while the canvas keeps --k.
  var scale = 0;
  function layout() {
    var root = document.documentElement;
    var device = $("[data-device]");
    var screen = $("[data-screen]");
    if (!device || !screen) {
      return;
    }
    var wide = window.innerWidth > window.innerHeight && window.innerHeight < 600;
    root.dataset.layout = wide ? "wide" : "tall";
    root.style.setProperty("--k", "1");
    root.style.setProperty("--fit", "1");
    // What surrounds the screen at any scale: the bezel and the device's
    // padding, plus the controls on the side they sit (below or beside).
    var bezel = screen.parentElement;
    var pads = getComputedStyle(device);
    var padW = parseFloat(pads.paddingLeft) + parseFloat(pads.paddingRight);
    var padH = parseFloat(pads.paddingTop) + parseFloat(pads.paddingBottom);
    var bezelW = bezel.offsetWidth - screen.offsetWidth;
    var bezelH = bezel.offsetHeight - screen.offsetHeight;
    var chromeW = wide ? device.offsetWidth - screen.offsetWidth : bezelW + padW;
    var chromeH = wide ? bezelH + padH : device.offsetHeight - screen.offsetHeight;
    var slot = device.parentElement.clientWidth;
    var pad = parseFloat(getComputedStyle(root).getPropertyValue("--page-pad"));
    pad = isNaN(pad) ? 16 : pad;
    var availW = Math.min(slot, window.innerWidth - 2 * pad) - chromeW;
    var availH = window.innerHeight - 2 * pad - chromeH;
    var fit = Math.min(MAX_SCALE, availW / VW, availH / VH);
    scale = Math.max(1, Math.floor(fit));
    root.style.setProperty("--k", String(scale));
    root.style.setProperty("--fit", String(scale >= 2 ? scale : Math.max(1, fit)));
  }
  window.addEventListener("resize", layout);

  // love.js takes the canvas' CSS size from getBoundingClientRect, which
  // includes the --fit stretch; it would render at that size and the game
  // would letterbox itself at 1x. Report the unstretched box instead.
  function keepWholeScale() {
    var canvas = document.getElementById("canvas");
    canvas.getBoundingClientRect = function () {
      var r = Element.prototype.getBoundingClientRect.call(canvas);
      return new DOMRect(r.x, r.y, canvas.offsetWidth, canvas.offsetHeight);
    };
  }

  function keyEvent(type, name) {
    var key = KEYS[name];
    var canvas = document.getElementById("canvas");
    if (!key || !canvas) {
      return;
    }
    canvas.dispatchEvent(
      new KeyboardEvent(type, {
        key: key.key,
        code: key.code,
        keyCode: key.keyCode,
        which: key.keyCode,
        location: key.location || 0,
        bubbles: true,
        cancelable: true,
      })
    );
  }

  function light(button, on) {
    $$('[data-button="' + button + '"]').forEach(function (el) {
      el.classList.toggle("is-down", on);
    });
  }

  function press(button) {
    if (held[button] || !controls) {
      return;
    }
    held[button] = true;
    light(button, true);
    keyEvent("keydown", controls.buttons[button].keys[0]);
  }

  function release(button) {
    if (!held[button] || !controls) {
      return;
    }
    held[button] = false;
    light(button, false);
    keyEvent("keyup", controls.buttons[button].keys[0]);
  }

  // Real keys light the button they stand for.
  function onKey(e) {
    var button = byCode[e.code];
    if (button && !held[button]) {
      light(button, e.type === "keydown");
    }
  }

  function bindButtons() {
    $$(".face [data-button], .menu [data-button]").forEach(function (el) {
      var button = el.dataset.button;
      el.addEventListener("pointerdown", function (e) {
        e.preventDefault();
        el.setPointerCapture(e.pointerId);
        press(button);
      });
      ["pointerup", "pointercancel", "lostpointercapture"].forEach(function (type) {
        el.addEventListener(type, function () {
          release(button);
        });
      });
    });

    // The D-pad is one zone: the angle from its centre picks up to two
    // directions (diagonals), a small dead zone in the middle picks none.
    var dpad = $("[data-dpad]");
    var active = null;
    function aim(e) {
      var r = dpad.getBoundingClientRect();
      var dx = (e.clientX - (r.left + r.width / 2)) / (r.width / 2);
      var dy = (e.clientY - (r.top + r.height / 2)) / (r.height / 2);
      var want = {};
      if (Math.sqrt(dx * dx + dy * dy) > 0.25) {
        var angle = Math.atan2(dy, dx) * 180 / Math.PI;
        if (angle > -67.5 && angle < 67.5) want.right = true;
        if (angle > 112.5 || angle < -112.5) want.left = true;
        if (angle > 22.5 && angle < 157.5) want.down = true;
        if (angle < -22.5 && angle > -157.5) want.up = true;
      }
      DPAD.forEach(function (dir) {
        if (want[dir]) {
          press(dir);
        } else {
          release(dir);
        }
      });
    }
    function stop() {
      active = null;
      DPAD.forEach(release);
    }
    dpad.addEventListener("pointerdown", function (e) {
      e.preventDefault();
      active = e.pointerId;
      dpad.setPointerCapture(e.pointerId);
      aim(e);
    });
    dpad.addEventListener("pointermove", function (e) {
      if (e.pointerId === active) {
        aim(e);
      }
    });
    ["pointerup", "pointercancel", "lostpointercapture"].forEach(function (type) {
      dpad.addEventListener(type, function (e) {
        if (e.pointerId === active) {
          stop();
        }
      });
    });
    $(".controls").addEventListener("contextmenu", function (e) {
      e.preventDefault();
    });
  }

  function labels(keys) {
    return keys.map(function (name) {
      return KEYS[name] ? KEYS[name].label : name;
    });
  }

  function fill(data) {
    controls = data;
    document.title = data.title + " · play in your browser";
    $("[data-title]").textContent = data.title;
    $("[data-title-heading]").textContent = data.title + " in your browser";

    Object.keys(data.buttons).forEach(function (button) {
      data.buttons[button].keys.forEach(function (name) {
        if (KEYS[name]) {
          byCode[KEYS[name].code] = button;
        }
      });
      var used = data.buttons[button].actions.length > 0;
      $$('[data-button="' + button + '"]').forEach(function (el) {
        el.classList.toggle("is-unused", !used);
      });
      $$('[data-hint="' + button + '"]').forEach(function (el) {
        el.textContent = used ? labels(data.buttons[button].keys)[0] : "";
      });
    });
    $$('[data-hint="dpad"]').forEach(function (el) {
      el.textContent = "Arrows";
    });

    var rows = [];
    var dpadActions = [];
    DPAD.forEach(function (dir) {
      dpadActions = dpadActions.concat(data.buttons[dir].actions);
    });
    if (dpadActions.length > 0) {
      rows.push(["D-pad", "↑ ↓ ← → or W A S D", dpadActions.join(", ")]);
    }
    ["a", "b", "x", "y", "start", "select"].forEach(function (button) {
      var b = data.buttons[button];
      if (b.actions.length > 0) {
        rows.push([BUTTON_NAMES[button], labels(b.keys).join(" or "), b.actions.join(", ")]);
      }
    });
    var body = $("[data-legend]");
    rows.forEach(function (row) {
      var tr = document.createElement("tr");
      row.forEach(function (text, i) {
        var cell = document.createElement(i === 0 ? "th" : "td");
        if (i === 0) {
          cell.scope = "row";
        }
        cell.textContent = text;
        tr.appendChild(cell);
      });
      body.appendChild(tr);
    });
  }

  // The LED lights once the game runs (player.js clears the spinner's class).
  function watchSpinner() {
    var spinner = document.getElementById("spinner");
    var led = $("[data-led]");
    new MutationObserver(function () {
      led.classList.toggle("is-on", spinner.className === "");
      led.classList.toggle("is-error", spinner.className === "error");
    }).observe(spinner, { attributes: true, attributeFilter: ["class"] });
  }

  document.addEventListener("DOMContentLoaded", function () {
    keepWholeScale();
    layout();
    bindButtons();
    bindSound();
    watchSpinner();
    window.addEventListener("keydown", onKey, true);
    window.addEventListener("keyup", onKey, true);
    fetch("controls.json")
      .then(function (r) {
        return r.json();
      })
      .then(fill)
      .catch(function (err) {
        console.warn("controls.json:", err);
      });
  });
})();
