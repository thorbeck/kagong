(function polyfill() {
  const relList = document.createElement("link").relList;
  if (relList && relList.supports && relList.supports("modulepreload")) return;
  for (const link of document.querySelectorAll('link[rel="modulepreload"]')) processPreload(link);
  new MutationObserver((mutations) => {
    for (const mutation of mutations) {
      if (mutation.type !== "childList") continue;
      for (const node of mutation.addedNodes) if (node.tagName === "LINK" && node.rel === "modulepreload") processPreload(node);
    }
  }).observe(document, {
    childList: true,
    subtree: true
  });
  function getFetchOpts(link) {
    const fetchOpts = {};
    if (link.integrity) fetchOpts.integrity = link.integrity;
    if (link.referrerPolicy) fetchOpts.referrerPolicy = link.referrerPolicy;
    if (link.crossOrigin === "use-credentials") fetchOpts.credentials = "include";
    else if (link.crossOrigin === "anonymous") fetchOpts.credentials = "omit";
    else fetchOpts.credentials = "same-origin";
    return fetchOpts;
  }
  function processPreload(link) {
    if (link.ep) return;
    link.ep = true;
    const fetchOpts = getFetchOpts(link);
    fetch(link.href, fetchOpts);
  }
})();
var T = Object.defineProperty;
var C = (e) => {
  throw TypeError(e);
};
var b = (e, t) => T(e, "name", { value: t, configurable: true });
var R = (e, t, o) => t.has(e) || C("Cannot " + o);
var S = (e, t, o) => (R(e, t, "read from private field"), o ? o.call(e) : t.get(e)), x = (e, t, o) => t.has(e) ? C("Cannot add the same private member more than once") : t instanceof WeakSet ? t.add(e) : t.set(e, o), N = (e, t, o, r) => (R(e, t, "write to private field"), t.set(e, o), o);
function d(e, t, ...o) {
  if (typeof e == "function")
    return e(t, ...o);
  const r = document.createElement(e);
  return t && Object.entries(t).forEach(([n, a]) => {
    if (n === "className")
      r.className = String(a);
    else if (n === "style" && typeof a == "object")
      Object.assign(r.style, a);
    else if (n.startsWith("on") && typeof a == "function") {
      const c = n.substring(2).toLowerCase();
      r.addEventListener(c, a);
    } else n.startsWith("aria-") && typeof a == "boolean" ? r.setAttribute(n, String(a)) : typeof a == "boolean" ? a && r.setAttribute(n, "") : a != null && r.setAttribute(n, String(a));
  }), h(r, o), r;
}
b(d, "h");
function U(e, ...t) {
  const o = document.createDocumentFragment();
  return h(o, t), o;
}
b(U, "Fragment");
function h(e, t) {
  t.forEach((o) => {
    if (Array.isArray(o)) {
      h(e, o);
      return;
    }
    o == null || o === false || o === true || (typeof o == "string" || typeof o == "number" ? e.appendChild(document.createTextNode(String(o))) : o instanceof Node && e.appendChild(o));
  });
}
b(h, "appendChildren");
var m;
const f = class f2 extends HTMLElement {
  constructor(o = []) {
    super();
    x(this, m);
    N(this, m, o), this.attachShadow({ mode: "open" });
  }
  connectedCallback() {
    this.shadowRoot && (this.shadowRoot.adoptedStyleSheets = [...S(this, m)]), this.render();
  }
  attributeChangedCallback(o, r, n) {
    r !== n && this.isConnected && this.render();
  }
};
m = /* @__PURE__ */ new WeakMap(), b(f, "EmblaComponent");
let u = f;
const p = class p2 extends HTMLElement {
  routes = [];
  notFoundRoute = null;
  baseRoute = null;
  constructor() {
    super(), this.attachShadow({ mode: "open" });
  }
  connectedCallback() {
    this.collectRoutes(), this.setupNavigationListeners(), this.navigate(window.location.pathname);
  }
  disconnectedCallback() {
    window.removeEventListener("popstate", this.handlePopState), window.removeEventListener(
      "embla:navigate",
      this.handleNavigationEvent
    );
  }
  collectRoutes() {
    this.routes = [], this.notFoundRoute = null, this.baseRoute = null;
    const t = Array.from(this.querySelectorAll("embla-route"));
    for (const o of t) {
      const r = o.getAttribute("path"), n = o.getAttribute("component"), a = o.getAttribute("title"), c = o.hasAttribute("base"), s = o.hasAttribute("notfound"), l = {
        path: r || "/",
        component: n || void 0,
        title: a || void 0,
        element: o
      };
      c ? this.baseRoute = l : s ? this.notFoundRoute = l : this.routes.push(l);
    }
  }
  setupNavigationListeners() {
    window.addEventListener("popstate", this.handlePopState), window.addEventListener("embla:navigate", this.handleNavigationEvent);
  }
  handlePopState = /* @__PURE__ */ b(() => {
    this.navigate(window.location.pathname);
  }, "handlePopState");
  handleNavigationEvent = /* @__PURE__ */ b((t) => {
    const { path: o, replace: r } = t.detail;
    this.navigate(o, r);
  }, "handleNavigationEvent");
  navigate(t, o = false) {
    const r = new URL(t, window.location.href), n = r.pathname;
    if ((n === "/" || n === "") && this.baseRoute) {
      this.renderRoute(this.baseRoute, {}, n, r.searchParams), this.updateHistory(t, o);
      return;
    }
    const a = this.matchRoute(n);
    a ? (this.renderRoute(
      a.route,
      a.params,
      n,
      r.searchParams
    ), this.updateHistory(t, o)) : this.notFoundRoute && (this.renderRoute(
      this.notFoundRoute,
      {},
      n,
      r.searchParams
    ), this.updateHistory(t, o));
  }
  matchRoute(t) {
    for (const o of this.routes) {
      const r = this.matchPattern(o.path, t);
      if (r !== null)
        return { route: o, params: r };
    }
    return null;
  }
  matchPattern(t, o) {
    const r = [], n = t.replace(/:[^/]+/g, (l) => (r.push(l.substring(1)), "([^/]+)")), a = new RegExp(`^${n}$`), c = o.match(a);
    if (!c)
      return null;
    const s = {};
    return r.forEach((l, i) => {
      s[l] = c[i + 1] || "";
    }), s;
  }
  updateHistory(t, o) {
    o ? window.history.replaceState({}, "", t) : `${window.location.pathname}${window.location.search}${window.location.hash}` !== t && window.history.pushState({}, "", t);
  }
  renderRoute(t, o, r, n) {
    if (t.title && (document.title = t.title), t.component) {
      const a = document.createElement(t.component), c = a;
      c.params = o, c.query = n, c.path = r, Object.entries(o).forEach(([s, l]) => {
        a.setAttribute(s, l);
      }), this.shadowRoot?.replaceChildren(a);
    } else if (t.element) {
      const a = Array.from(
        t.element.childNodes,
        (c) => c.cloneNode(true)
      );
      this.shadowRoot?.replaceChildren(...a);
    }
    this.dispatchEvent(new CustomEvent("route-change", {
      detail: {
        path: r,
        params: o,
        route: t
      },
      bubbles: true,
      composed: true
    }));
  }
};
b(p, "EmblaRouter");
const y = class y2 extends HTMLElement {
  // This component is purely declarative - it doesn't render anything
  // The embla-router reads its attributes to build the route table
  connectedCallback() {
    this.style.display = "none";
  }
};
b(y, "EmblaRoute");
const w = class w2 extends u {
  static get observedAttributes() {
    return ["href", "replace"];
  }
  render() {
    const t = this.getAttribute("href") || "/";
    if (this.shadowRoot) {
      const o = /* @__PURE__ */ d("a", { href: t, onClick: this.handleClick }, /* @__PURE__ */ d("slot", null));
      this.shadowRoot.replaceChildren(o);
    }
  }
  handleClick = /* @__PURE__ */ b((t) => {
    if (t.ctrlKey || t.metaKey || t.shiftKey || t.button !== 0 || new URL(this.getAttribute("href") || "/", window.location.href).origin !== window.location.origin)
      return;
    t.preventDefault();
    const o = this.getAttribute("href") || "/", r = this.hasAttribute("replace");
    window.dispatchEvent(
      new CustomEvent("embla:navigate", {
        detail: { path: o, replace: r },
        bubbles: true,
        composed: true
      })
    );
  }, "handleClick");
};
b(w, "EmblaLink");
const I = "*,*:before,*:after{box-sizing:border-box}button,input,select,textarea{font:inherit}img,picture,video,canvas,svg{display:block;max-inline-size:100%}", g = new CSSStyleSheet();
g.replaceSync(I);
const q = ':host{display:inline-block;--embla-button-primary-background: var( --embla-color-action-primary-bg-default, #f97316 );--embla-button-primary-background-hover: var( --embla-color-action-primary-bg-hover, #ea580c );--embla-button-primary-background-active: var( --embla-color-action-primary-bg-active, #c2410c );--embla-button-primary-border-color: var( --embla-color-action-primary-border-default, #ea580c );--embla-button-primary-border-color-hover: var( --embla-color-action-primary-border-hover, #c2410c );--embla-button-primary-border-color-active: var( --embla-color-action-primary-border-active, #c2410c );--embla-button-primary-color: var(--embla-color-action-primary-fg-default, #171717);--embla-button-primary-color-hover: var( --embla-color-action-primary-fg-hover, #171717 );--embla-button-primary-color-active: var( --embla-color-action-primary-fg-active, #ffffff );--embla-button-secondary-background: var( --embla-color-action-secondary-bg-default, transparent );--embla-button-secondary-background-hover: var( --embla-color-action-secondary-bg-hover, #fff7ed );--embla-button-secondary-background-active: var( --embla-color-action-secondary-bg-active, #ffedd5 );--embla-button-secondary-border-color: var( --embla-color-action-secondary-border-default, #c2410c );--embla-button-secondary-border-color-hover: var( --embla-color-action-secondary-border-hover, #c2410c );--embla-button-secondary-border-color-active: var( --embla-color-action-secondary-border-active, #9a3412 );--embla-button-secondary-color: var( --embla-color-action-secondary-fg-default, #c2410c );--embla-button-secondary-color-hover: var( --embla-color-action-secondary-fg-hover, #c2410c );--embla-button-secondary-color-active: var( --embla-color-action-secondary-fg-active, #9a3412 );--embla-button-tertiary-background: var( --embla-color-action-tertiary-bg-default, transparent );--embla-button-tertiary-background-hover: var( --embla-color-action-tertiary-bg-hover, #fff7ed );--embla-button-tertiary-background-active: var( --embla-color-action-tertiary-bg-active, #ffedd5 );--embla-button-tertiary-border-color: var( --embla-color-action-tertiary-border-default, transparent );--embla-button-tertiary-border-color-hover: var( --embla-color-action-tertiary-border-hover, transparent );--embla-button-tertiary-border-color-active: var( --embla-color-action-tertiary-border-active, transparent );--embla-button-tertiary-color: var( --embla-color-action-tertiary-fg-default, #c2410c );--embla-button-tertiary-color-hover: var( --embla-color-action-tertiary-fg-hover, #9a3412 );--embla-button-tertiary-color-active: var( --embla-color-action-tertiary-fg-active, #7c2d12 );--embla-button-danger-background: var(--embla-color-action-danger-bg-default, #b91c1c);--embla-button-danger-background-hover: var( --embla-color-action-danger-bg-hover, #991b1b );--embla-button-danger-background-active: var( --embla-color-action-danger-bg-active, #7f1d1d );--embla-button-danger-border-color: var( --embla-color-action-danger-border-default, #b91c1c );--embla-button-danger-border-color-hover: var( --embla-color-action-danger-border-hover, #991b1b );--embla-button-danger-border-color-active: var( --embla-color-action-danger-border-active, #7f1d1d );--embla-button-danger-color: var(--embla-color-action-danger-fg-default, #ffffff);--embla-button-danger-color-hover: var(--embla-color-action-danger-fg-hover, #ffffff);--embla-button-danger-color-active: var(--embla-color-action-danger-fg-active, #ffffff);--embla-button-background: var(--embla-button-primary-background);--embla-button-background-hover: var(--embla-button-primary-background-hover);--embla-button-background-active: var(--embla-button-primary-background-active);--embla-button-border-color: var(--embla-button-primary-border-color);--embla-button-border-color-hover: var(--embla-button-primary-border-color-hover);--embla-button-border-color-active: var(--embla-button-primary-border-color-active);--embla-button-color: var(--embla-button-primary-color);--embla-button-color-hover: var(--embla-button-primary-color-hover);--embla-button-color-active: var(--embla-button-primary-color-active)}:host([disabled]),:host([loading]){pointer-events:none}button{display:inline-flex;align-items:center;justify-content:center;gap:var(--embla-button-gap, .5rem);padding:var(--embla-button-padding, .5rem 1.25rem);border-radius:var(--embla-button-border-radius, 6px);border:var(--embla-button-border-width, 1px) solid var(--embla-button-border-color);font-size:var(--embla-button-font-size, .875rem);font-weight:var(--embla-button-font-weight, 500);font-family:inherit;line-height:var(--embla-button-line-height, 1.5);cursor:pointer;transition:var( --embla-button-transition, background-color .15s, border-color .15s, color .15s );white-space:nowrap;background-color:var(--embla-button-background);color:var(--embla-button-color)}button:hover:not(:disabled){background-color:var(--embla-button-background-hover, var(--embla-button-background));border-color:var(--embla-button-border-color-hover, var(--embla-button-border-color));color:var(--embla-button-color-hover, var(--embla-button-color))}button:active:not(:disabled){background-color:var(--embla-button-background-active, var(--embla-button-background-hover));border-color:var(--embla-button-border-color-active, var(--embla-button-border-color-hover));color:var(--embla-button-color-active, var(--embla-button-color-hover))}button:focus-visible{outline:var(--embla-button-focus-width, 2px) solid var(--embla-button-focus-color, var(--embla-color-focus-ring, #c2410c));outline-offset:var(--embla-button-focus-offset, 2px)}button:disabled{background-color:var( --embla-button-disabled-background, var(--embla-color-action-disabled-bg, #e5e5e5) );border-color:var( --embla-button-disabled-border-color, var(--embla-color-action-disabled-border, #e5e5e5) );color:var( --embla-button-disabled-color, var(--embla-color-action-disabled-fg, #525252) );opacity:var(--embla-button-disabled-opacity, 1);cursor:not-allowed}:host([loading]) button{background-color:var( --embla-button-loading-background, var(--embla-color-action-loading-bg, #f5f5f5) );border-color:var( --embla-button-loading-border-color, var(--embla-color-action-loading-border, #737373) );color:var( --embla-button-loading-color, var(--embla-color-action-loading-fg, #525252) )}:host([variant="secondary"]){--embla-button-background: var(--embla-button-secondary-background);--embla-button-background-hover: var(--embla-button-secondary-background-hover);--embla-button-background-active: var(--embla-button-secondary-background-active);--embla-button-border-color: var(--embla-button-secondary-border-color);--embla-button-border-color-hover: var(--embla-button-secondary-border-color-hover);--embla-button-border-color-active: var(--embla-button-secondary-border-color-active);--embla-button-color: var(--embla-button-secondary-color);--embla-button-color-hover: var(--embla-button-secondary-color-hover);--embla-button-color-active: var(--embla-button-secondary-color-active)}:host([variant="tertiary"]){--embla-button-background: var(--embla-button-tertiary-background);--embla-button-background-hover: var(--embla-button-tertiary-background-hover);--embla-button-background-active: var(--embla-button-tertiary-background-active);--embla-button-border-color: var(--embla-button-tertiary-border-color);--embla-button-border-color-hover: var(--embla-button-tertiary-border-color-hover);--embla-button-border-color-active: var(--embla-button-tertiary-border-color-active);--embla-button-color: var(--embla-button-tertiary-color);--embla-button-color-hover: var(--embla-button-tertiary-color-hover);--embla-button-color-active: var(--embla-button-tertiary-color-active)}:host([variant="danger"]){--embla-button-background: var(--embla-button-danger-background);--embla-button-background-hover: var(--embla-button-danger-background-hover);--embla-button-background-active: var(--embla-button-danger-background-active);--embla-button-border-color: var(--embla-button-danger-border-color);--embla-button-border-color-hover: var(--embla-button-danger-border-color-hover);--embla-button-border-color-active: var(--embla-button-danger-border-color-active);--embla-button-color: var(--embla-button-danger-color);--embla-button-color-hover: var(--embla-button-danger-color-hover);--embla-button-color-active: var(--embla-button-danger-color-active)}@media(forced-colors:active){button{border-color:ButtonText}button:focus-visible{outline-color:Highlight}}', j = new CSSStyleSheet();
j.replaceSync(q);
const k = class k2 extends u {
  constructor() {
    super([g, j]);
  }
  static get observedAttributes() {
    return ["variant", "disabled", "loading", "type"];
  }
  render() {
    if (!this.shadowRoot) return;
    const t = this.hasAttribute("disabled") || this.hasAttribute("loading"), o = this.getAttribute("type") ?? "button";
    this.shadowRoot.replaceChildren(
      /* @__PURE__ */ d("button", { part: "button", type: o, disabled: t }, /* @__PURE__ */ d("slot", null))
    );
  }
};
b(k, "EmblaButton");
let L = k, v = {};
function _(e) {
  v = { ...e };
}
b(_, "setIconRegistry");
function Z() {
  v = {};
}
b(Z, "clearIconRegistry");
function K(e) {
  return v[e];
}
b(K, "getIcon");
function B(e) {
  return Object.prototype.hasOwnProperty.call(v, e);
}
b(B, "hasIcon");
function G() {
  return { ...v };
}
b(G, "getIconRegistry");
const D = "._icon_zgdeq_1{display:inline-block;flex-shrink:0;vertical-align:middle;color:var(--embla-icon-color, currentColor)}._icon-missing_zgdeq_8{opacity:.5;border:1px dashed currentColor}", H = new CSSStyleSheet();
H.replaceSync(D);
const A = class A2 extends u {
  constructor() {
    super([g, H]);
  }
  static get observedAttributes() {
    return ["name", "size", "stroke-width", "color"];
  }
  render() {
    if (!this.shadowRoot) return;
    const t = this.getAttribute("name"), o = this.getAttribute("size") ?? "24", r = this.getAttribute("stroke-width") ?? "1.5", n = this.getAttribute("color");
    if (!t || !B(t)) {
      this.shadowRoot.replaceChildren(
        /* @__PURE__ */ d(
          "svg",
          {
            className: "icon icon-missing",
            viewBox: "0 0 24 24",
            width: o,
            height: o,
            "aria-label": `Icon not found: ${t || "unknown"}`,
            role: "img"
          }
        )
      );
      return;
    }
    const a = K(t);
    if (!a) {
      this.shadowRoot.replaceChildren(
        /* @__PURE__ */ d(
          "svg",
          {
            className: "icon icon-missing",
            viewBox: "0 0 24 24",
            width: o,
            height: o,
            "aria-label": `Icon not found: ${t}`,
            role: "img"
          }
        )
      );
      return;
    }
    const c = document.createElementNS("http://www.w3.org/2000/svg", "svg");
    c.setAttribute("class", "icon"), c.setAttribute("viewBox", a.viewBox), c.setAttribute("width", o), c.setAttribute("height", o), c.setAttribute("aria-label", t), c.setAttribute("role", "img"), c.setAttribute("part", "svg"), n && (c.style.color = n);
    const s = a.nodes ?? (a.paths ?? []).map((l) => ({
      tag: "path",
      attributes: { d: l }
    }));
    for (const l of s) {
      const i = document.createElementNS(
        "http://www.w3.org/2000/svg",
        l.tag
      );
      for (const [F, O] of Object.entries(l.attributes))
        i.setAttribute(F, O);
      i.setAttribute("fill", "none"), i.setAttribute("stroke", "currentColor"), i.setAttribute("stroke-width", r), i.setAttribute("stroke-linecap", "round"), i.setAttribute("stroke-linejoin", "round"), i.setAttribute("part", "path"), c.appendChild(i);
    }
    this.shadowRoot.replaceChildren(c);
  }
};
b(A, "EmblaIcon");
function M(e) {
  const t = e.replace(/([a-z0-9])([A-Z])/g, "$1-$2").toLowerCase();
  if (!/^[a-z][a-z0-9]*(?:-[a-z0-9]+)+$/.test(t))
    throw new TypeError(
      `Cannot derive a valid custom-element name from "${e}". Component class names must contain at least two words, for example "ProfileCard".`
    );
  return t;
}
b(M, "toKebabCase");
const J = {
  /**
   * Registers a custom element, deriving the tag name from the class name.
   * `DemoBasic` → `demo-basic`, `EmblaRouter` → `embla-router`, etc.
   *
   * Registration is explicit so importing a component module has no side
   * effects. Re-registering the same constructor is safe; a tag-name collision
   * throws instead of leaving the application with a different component.
   */
  register(e) {
    const t = M(e.name), o = customElements.get(t);
    if (o && o !== e)
      throw new Error(
        `Cannot register "${e.name}" as <${t}> because that tag name belongs to another custom-element constructor.`
      );
    return o || customElements.define(t, e), t;
  }
};
function __classPrivateFieldGet(receiver, state, kind, f3) {
  if (kind === "a" && !f3) throw new TypeError("Private accessor was defined without a getter");
  if (typeof state === "function" ? receiver !== state || !f3 : !state.has(receiver)) throw new TypeError("Cannot read private member from an object whose class did not declare it");
  return kind === "m" ? f3 : kind === "a" ? f3.call(receiver) : f3 ? f3.value : state.get(receiver);
}
function __classPrivateFieldSet(receiver, state, value, kind, f3) {
  if (typeof state === "function" ? receiver !== state || true : !state.has(receiver)) throw new TypeError("Cannot write private member to an object whose class did not declare it");
  return state.set(receiver, value), value;
}
typeof SuppressedError === "function" ? SuppressedError : function(error, suppressed, message) {
  var e = new Error(message);
  return e.name = "SuppressedError", e.error = error, e.suppressed = suppressed, e;
};
var _Channel_instances, _Channel_onmessage, _Channel_nextMessageIndex, _Channel_pendingMessages, _Channel_messageEndIndex, _Channel_deliver, _Resource_rid;
const SERIALIZE_TO_IPC_FN = "__TAURI_TO_IPC_KEY__";
function transformCallback(callback, once = false) {
  return window.__TAURI_INTERNALS__.transformCallback(callback, once);
}
class Channel {
  constructor(onmessage) {
    _Channel_instances.add(this);
    _Channel_onmessage.set(this, void 0);
    _Channel_nextMessageIndex.set(this, 0);
    _Channel_pendingMessages.set(this, []);
    _Channel_messageEndIndex.set(this, void 0);
    __classPrivateFieldSet(this, _Channel_onmessage, onmessage || (() => {
    }));
    this.id = transformCallback((rawMessage) => {
      const index = rawMessage.index;
      if ("end" in rawMessage) {
        if (index == __classPrivateFieldGet(this, _Channel_nextMessageIndex, "f")) {
          this.cleanupCallback();
        } else {
          __classPrivateFieldSet(this, _Channel_messageEndIndex, index);
        }
        return;
      }
      const message = rawMessage.message;
      if (index == __classPrivateFieldGet(this, _Channel_nextMessageIndex, "f")) {
        __classPrivateFieldGet(this, _Channel_instances, "m", _Channel_deliver).call(this, message);
        __classPrivateFieldSet(this, _Channel_nextMessageIndex, __classPrivateFieldGet(this, _Channel_nextMessageIndex, "f") + 1);
        while (__classPrivateFieldGet(this, _Channel_nextMessageIndex, "f") in __classPrivateFieldGet(this, _Channel_pendingMessages, "f")) {
          const message2 = __classPrivateFieldGet(this, _Channel_pendingMessages, "f")[__classPrivateFieldGet(this, _Channel_nextMessageIndex, "f")];
          __classPrivateFieldGet(this, _Channel_instances, "m", _Channel_deliver).call(this, message2);
          delete __classPrivateFieldGet(this, _Channel_pendingMessages, "f")[__classPrivateFieldGet(this, _Channel_nextMessageIndex, "f")];
          __classPrivateFieldSet(this, _Channel_nextMessageIndex, __classPrivateFieldGet(this, _Channel_nextMessageIndex, "f") + 1);
        }
        if (__classPrivateFieldGet(this, _Channel_nextMessageIndex, "f") === __classPrivateFieldGet(this, _Channel_messageEndIndex, "f")) {
          this.cleanupCallback();
        }
      } else {
        __classPrivateFieldGet(this, _Channel_pendingMessages, "f")[index] = message;
      }
    });
  }
  cleanupCallback() {
    window.__TAURI_INTERNALS__.unregisterCallback(this.id);
  }
  /**
   * The handler called for every message sent by the Rust side of this channel.
   *
   * Assigning a new handler replaces the previous one; messages that arrived
   * before a handler was set are not replayed, so set it (or pass it to the
   * constructor) before sending the channel to the backend.
   */
  set onmessage(handler) {
    __classPrivateFieldSet(this, _Channel_onmessage, handler);
  }
  get onmessage() {
    return __classPrivateFieldGet(this, _Channel_onmessage, "f");
  }
  [(_Channel_onmessage = /* @__PURE__ */ new WeakMap(), _Channel_nextMessageIndex = /* @__PURE__ */ new WeakMap(), _Channel_pendingMessages = /* @__PURE__ */ new WeakMap(), _Channel_messageEndIndex = /* @__PURE__ */ new WeakMap(), _Channel_instances = /* @__PURE__ */ new WeakSet(), _Channel_deliver = function _Channel_deliver2(message) {
    try {
      __classPrivateFieldGet(this, _Channel_onmessage, "f").call(this, message);
    } catch (error) {
      queueMicrotask(() => {
        throw error;
      });
    }
  }, SERIALIZE_TO_IPC_FN)]() {
    return `__CHANNEL__:${this.id}`;
  }
  toJSON() {
    return this[SERIALIZE_TO_IPC_FN]();
  }
}
async function invoke(cmd, args = {}, options) {
  return window.__TAURI_INTERNALS__.invoke(cmd, args, options);
}
class Resource {
  get rid() {
    return __classPrivateFieldGet(this, _Resource_rid, "f");
  }
  constructor(rid) {
    _Resource_rid.set(this, void 0);
    __classPrivateFieldSet(this, _Resource_rid, rid);
  }
  /**
   * Destroys and cleans up this resource from memory.
   * **You should not call any method on this object anymore and should drop any reference to it.**
   *
   * @remarks Uses the `core:resources:allow-close` permission, which is part of
   * the `core:resources:default` permission set enabled by default.
   */
  async close() {
    return invoke("plugin:resources|close", {
      rid: this.rid
    });
  }
  async [(_Resource_rid = /* @__PURE__ */ new WeakMap(), Symbol.asyncDispose)]() {
    await this.close();
  }
}
function buttonsToRust(buttons) {
  if (buttons === void 0) {
    return void 0;
  }
  if (typeof buttons === "string") {
    return buttons;
  } else if ("ok" in buttons && "cancel" in buttons) {
    return { OkCancelCustom: [buttons.ok, buttons.cancel] };
  } else if ("yes" in buttons && "no" in buttons && "cancel" in buttons) {
    return {
      YesNoCancelCustom: [buttons.yes, buttons.no, buttons.cancel]
    };
  } else if ("ok" in buttons) {
    return { OkCustom: buttons.ok };
  }
  return void 0;
}
async function save(options = {}) {
  if (typeof options === "object") {
    Object.freeze(options);
  }
  return await invoke("plugin:dialog|save", { options });
}
async function messageCommand(message, options) {
  return await invoke("plugin:dialog|message", {
    message,
    title: options?.title,
    kind: options?.kind,
    buttons: buttonsToRust(options?.buttons)
  });
}
async function confirm(message, options) {
  const opts = typeof options === "string" ? { title: options } : options;
  const customButtons = opts?.okLabel || opts?.cancelLabel;
  const okLabel = opts?.okLabel ?? "Ok";
  return await messageCommand(message, {
    title: opts?.title,
    kind: opts?.kind,
    buttons: customButtons ? { ok: okLabel, cancel: opts.cancelLabel ?? "Cancel" } : "OkCancel"
  }) === okLabel;
}
class Update extends Resource {
  /**
   * Creates an update from the metadata returned by the backend.
   * You should not need to call this yourself, use {@linkcode check} instead.
   *
   * @param metadata The update information returned by the backend, including the resource identifier of the update.
   *
   * @example
   * ```typescript
   * import { check } from '@tauri-apps/plugin-updater';
   * // the update instance is created for you by `check`
   * const update = await check();
   * ```
   */
  constructor(metadata) {
    super(metadata.rid);
    this.available = true;
    this.currentVersion = metadata.currentVersion;
    this.version = metadata.version;
    this.date = metadata.date;
    this.body = metadata.body;
    this.rawJson = metadata.rawJson;
  }
  /**
   * Downloads the updater package. Call {@linkcode install} later to install it.
   *
   * @example
   * ```typescript
   * import { check } from '@tauri-apps/plugin-updater';
   *
   * const update = await check();
   * if (update) {
   *   let downloaded = 0;
   *   await update.download((event) => {
   *     if (event.event === 'Progress') {
   *       downloaded += event.data.chunkLength;
   *       console.log(`downloaded ${downloaded} bytes`);
   *     }
   *   });
   *   await update.install();
   * }
   * ```
   *
   * @param onEvent Callback invoked with a `Started` event when the first chunk is received, a `Progress` event for every downloaded chunk and a `Finished` event when the download completes.
   * @param options The headers and the timeout to use for the download request.
   */
  async download(onEvent, options) {
    const channel = new Channel();
    if (onEvent) {
      channel.onmessage = onEvent;
    }
    const downloadedBytesRid = await invoke("plugin:updater|download", {
      onEvent: channel,
      rid: this.rid,
      ...options,
      headers: toRustHeaders(options?.headers)
    });
    await this.downloadedBytes?.close().catch(() => {
    });
    this.downloadedBytes = new Resource(downloadedBytesRid);
  }
  /**
   * Install downloaded updater package. Must be called after {@linkcode download}.
   *
   * ## Platform-specific:
   *
   * - **Windows:** This function exits the app after launching the updater installer successfully
   * - **macOS / Linux:** You need to relaunch the app to run the newly install version
   *
   * @example
   * ```typescript
   * import { check } from '@tauri-apps/plugin-updater';
   *
   * const update = await check();
   * if (update) {
   *   await update.download();
   *   await update.install();
   * }
   * ```
   *
   * @param options Options for the installation, such as whether the Windows installer should restart the app afterwards.
   */
  async install(options) {
    if (!this.downloadedBytes) {
      throw new Error("Update.install called before Update.download");
    }
    await invoke("plugin:updater|install", {
      updateRid: this.rid,
      bytesRid: this.downloadedBytes.rid,
      ...options
    });
    this.downloadedBytes = void 0;
  }
  /**
   * Downloads the updater package and installs it
   *
   * ## Platform-specific:
   *
   * - **Windows:** This function exits the app after launching the updater installer successfully
   * - **macOS / Linux:** You need to relaunch the app to run the newly install version
   *
   * @example
   * ```typescript
   * import { check } from '@tauri-apps/plugin-updater';
   *
   * const update = await check();
   * if (update) {
   *   await update.downloadAndInstall((event) => {
   *     console.log(event.event);
   *   });
   * }
   * ```
   *
   * @param onEvent Callback invoked with a `Started` event when the first chunk is received, a `Progress` event for every downloaded chunk and a `Finished` event when the download completes.
   * @param options The headers and the timeout to use for the download request, and the installation options.
   */
  async downloadAndInstall(onEvent, options) {
    const channel = new Channel();
    if (onEvent) {
      channel.onmessage = onEvent;
    }
    await invoke("plugin:updater|download_and_install", {
      onEvent: channel,
      rid: this.rid,
      ...options,
      headers: toRustHeaders(options?.headers)
    });
  }
  /**
   * Releases the update resource and the downloaded bytes held by the backend.
   *
   * @example
   * ```typescript
   * import { check } from '@tauri-apps/plugin-updater';
   *
   * const update = await check();
   * if (update) {
   *   await update.close();
   * }
   * ```
   */
  async close() {
    await this.downloadedBytes?.close();
    await super.close();
  }
}
async function check(options) {
  const metadata = await invoke("plugin:updater|check", {
    ...options,
    headers: toRustHeaders(options?.headers)
  });
  return metadata ? new Update(metadata) : null;
}
function toRustHeaders(headers) {
  return headers ? Array.from(new Headers(headers).entries()) : void 0;
}
const styles = ':host {\r\n  --report-bg: var(--embla-color-background);\r\n  --report-surface: var(--embla-color-surface);\r\n  --report-surface-subtle: var(--embla-color-surface-subtle);\r\n  --report-text: var(--embla-color-text-primary);\r\n  --report-muted: var(--embla-color-text-secondary);\r\n  --report-line: var(--embla-color-border-decorative);\r\n  --report-accent: var(--embla-color-brand);\r\n  --report-action: var(--embla-color-feedback-error-fg);\r\n  --report-review: var(--embla-color-feedback-warning-fg);\r\n  --report-info: var(--embla-color-feedback-info-fg);\r\n  --report-pass: var(--embla-color-feedback-success-fg);\r\n  display: block;\r\n  min-height: 100vh;\r\n  color: var(--report-text);\r\n  background: var(--report-bg);\r\n  font-family: system-ui, -apple-system, "Segoe UI", sans-serif;\r\n  line-height: 1.5;\r\n}\r\n\r\n* { box-sizing: border-box; }\r\n\r\n.visually-hidden {\r\n  position: absolute;\r\n  width: 1px;\r\n  height: 1px;\r\n  padding: 0;\r\n  margin: -1px;\r\n  overflow: hidden;\r\n  clip: rect(0, 0, 0, 0);\r\n  white-space: nowrap;\r\n  border: 0;\r\n}\r\n\r\n.report {\r\n  width: min(1120px, calc(100% - 32px));\r\n  margin-inline: auto;\r\n  padding-block: 40px 72px;\r\n}\r\n\r\n.report__header,\r\n.section__heading,\r\n.finding__header,\r\n.observation__heading {\r\n  display: flex;\r\n  align-items: center;\r\n  justify-content: space-between;\r\n  gap: 16px;\r\n}\r\n\r\n.report__header h1,\r\n.section h2,\r\n.category h2,\r\n.finding__title,\r\n.observation h3 {\r\n  margin: 0;\r\n}\r\n\r\n.report__header h1 {\r\n  font-size: clamp(1.75rem, 3vw, 2.4rem);\r\n  line-height: 1.05;\r\n  letter-spacing: -.035em;\r\n}\r\n\r\n.eyebrow {\r\n  margin: 0 0 7px;\r\n  color: var(--embla-color-text-accent);\r\n  font-size: .72rem;\r\n  font-weight: 800;\r\n  letter-spacing: .11em;\r\n  text-transform: uppercase;\r\n}\r\n\r\n.collection-status,\r\n.status,\r\n.priority {\r\n  display: inline-flex;\r\n  align-items: center;\r\n  gap: 8px;\r\n  width: fit-content;\r\n  border-radius: 999px;\r\n  padding: 6px 10px;\r\n  font-size: .78rem;\r\n  font-weight: 800;\r\n  white-space: nowrap;\r\n}\r\n\r\n.status__marker {\r\n  width: 7px;\r\n  height: 7px;\r\n  border-radius: 50%;\r\n  background: currentColor;\r\n}\r\n\r\n.collection-status {\r\n  color: var(--embla-color-feedback-info-fg);\r\n  background: var(--embla-color-feedback-info-bg);\r\n  border: 1px solid color-mix(in srgb, var(--embla-color-feedback-info-fg) 24%, transparent);\r\n}\r\n\r\n.collection-status--partial,\r\n.collection-status--unknown {\r\n  color: var(--report-review);\r\n  background: var(--embla-color-feedback-warning-bg);\r\n  border-color: color-mix(in srgb, var(--report-review) 24%, transparent);\r\n}\r\n\r\n.overview,\r\n.section,\r\n.finding,\r\n.observation,\r\n.issue-list li {\r\n  border: 1px solid var(--report-line);\r\n  border-radius: 14px;\r\n  background: var(--report-surface);\r\n}\r\n\r\n.overview {\r\n  margin-top: 28px;\r\n  overflow: hidden;\r\n  box-shadow: 0 16px 40px rgb(23 23 23 / 6%);\r\n}\r\n\r\n.overview__grid,\r\n.metadata {\r\n  display: grid;\r\n  grid-template-columns: repeat(4, minmax(0, 1fr));\r\n  gap: 16px;\r\n  margin: 0;\r\n  padding: 20px;\r\n}\r\n\r\n.overview__grid div,\r\n.metadata div { min-width: 0; }\r\n\r\ndt {\r\n  color: var(--report-muted);\r\n  font-size: .72rem;\r\n  font-weight: 800;\r\n  letter-spacing: .055em;\r\n  text-transform: uppercase;\r\n}\r\n\r\ndd {\r\n  margin: 5px 0 0;\r\n  overflow-wrap: anywhere;\r\n  font-weight: 650;\r\n}\r\n\r\n.overview__counts {\r\n  display: grid;\r\n  grid-template-columns: repeat(3, 1fr);\r\n  border-top: 1px solid var(--report-line);\r\n  background: var(--report-surface-subtle);\r\n}\r\n\r\n.overview__counts div {\r\n  display: flex;\r\n  align-items: baseline;\r\n  gap: 8px;\r\n  padding: 18px 20px;\r\n  border-right: 1px solid var(--report-line);\r\n}\r\n\r\n.overview__counts div:last-child { border-right: 0; }\r\n.overview__counts strong { font-size: 1.55rem; line-height: 1; }\r\n.overview__counts span { color: var(--report-muted); font-size: .86rem; }\r\n\r\n.section {\r\n  margin-top: 24px;\r\n  padding: 20px;\r\n  box-shadow: 0 10px 28px rgb(23 23 23 / 4%);\r\n}\r\n\r\n.section__heading {\r\n  align-items: end;\r\n  margin-bottom: 16px;\r\n  padding-bottom: 14px;\r\n  border-bottom: 1px solid var(--report-line);\r\n}\r\n\r\n.section__heading h2 {\r\n  font-size: 1.12rem;\r\n  letter-spacing: -.015em;\r\n}\r\n\r\n.section__heading p {\r\n  max-width: 430px;\r\n  margin: 0;\r\n  color: var(--report-muted);\r\n  text-align: right;\r\n  font-size: .82rem;\r\n}\r\n\r\n.findings,\r\n.category__grid { display: grid; gap: 12px; }\r\n\r\n.finding {\r\n  position: relative;\r\n  padding: 16px;\r\n  border-inline-start: 4px solid var(--report-info);\r\n}\r\n\r\n.finding__header { justify-content: flex-start; }\r\n.finding__title { margin-top: 10px; font-size: 1.08rem; }\r\n.finding__description,\r\n.finding__context { margin: 8px 0 0; }\r\n.finding__context { color: var(--report-muted); }\r\n\r\n.status--fail {\r\n  color: var(--report-action);\r\n  background: var(--embla-color-feedback-error-bg);\r\n  border: 1px solid color-mix(in srgb, var(--report-action) 18%, transparent);\r\n}\r\n\r\n.status--warn {\r\n  color: var(--report-review);\r\n  background: var(--embla-color-feedback-warning-bg);\r\n  border: 1px solid color-mix(in srgb, var(--report-review) 18%, transparent);\r\n}\r\n\r\n.status--unknown,\r\n.status--info {\r\n  color: var(--report-info);\r\n  background: var(--embla-color-feedback-info-bg);\r\n  border: 1px solid color-mix(in srgb, var(--report-info) 18%, transparent);\r\n}\r\n\r\n.status--pass {\r\n  color: var(--report-pass);\r\n  background: var(--embla-color-feedback-success-bg);\r\n  border: 1px solid color-mix(in srgb, var(--report-pass) 18%, transparent);\r\n}\r\n\r\n.finding:has(.status--fail) { border-inline-start-color: var(--report-action); }\r\n.finding:has(.status--warn) { border-inline-start-color: var(--report-review); }\r\n.finding:has(.status--pass) { border-inline-start-color: var(--report-pass); }\r\n\r\n.priority {\r\n  color: var(--report-muted);\r\n  border: 1px solid var(--report-line);\r\n  background: var(--report-surface-subtle);\r\n}\r\n\r\n.recommendation {\r\n  margin-top: 12px;\r\n  padding: 12px;\r\n  border-left: 3px solid var(--embla-color-brand);\r\n  border-radius: 0 8px 8px 0;\r\n  background: var(--embla-color-selected-bg);\r\n  color: var(--embla-color-selected-fg);\r\n}\r\n\r\n.recommendation h4 { margin: 0 0 4px; }\r\n.recommendation p { margin: 0; }\r\n\r\ndetails { margin-top: 12px; }\r\n\r\nsummary {\r\n  width: fit-content;\r\n  cursor: pointer;\r\n  color: var(--embla-color-link);\r\n  font-weight: 800;\r\n}\r\n\r\nsummary:focus-visible,\r\na:focus-visible,\r\nbutton:focus-visible {\r\n  outline: 3px solid var(--embla-color-focus-ring);\r\n  outline-offset: 3px;\r\n}\r\n\r\ndetails dl,\r\n.metadata { margin-top: 12px; }\r\n\r\ndetails dl {\r\n  display: grid;\r\n  grid-template-columns: minmax(120px, 180px) minmax(0, 1fr);\r\n  gap: 8px 16px;\r\n  padding: 12px;\r\n  border-radius: 8px;\r\n  background: var(--report-surface-subtle);\r\n}\r\n\r\ndetails dd { margin: 0; }\r\n\r\npre {\r\n  margin: 0;\r\n  white-space: pre-wrap;\r\n  overflow-wrap: anywhere;\r\n  font: 0.82rem/1.5 ui-monospace, SFMono-Regular, Consolas, monospace;\r\n}\r\n\r\n.category { margin-top: 16px; }\r\n.category h2 {\r\n  font-size: .82rem;\r\n  color: var(--report-muted);\r\n  letter-spacing: .065em;\r\n  text-transform: uppercase;\r\n}\r\n\r\n.category__grid {\r\n  grid-template-columns: repeat(2, minmax(0, 1fr));\r\n  margin-top: 8px;\r\n}\r\n\r\n.observation { padding: 12px; }\r\n.observation--limited { border-style: dashed; }\r\n.observation__heading h3 { font-size: .92rem; overflow-wrap: anywhere; }\r\n.observation__status { color: var(--report-muted); font-size: .78rem; }\r\n.observation__value { margin: 10px 0 0; }\r\n.empty-state { margin: 12px 0 0; color: var(--report-muted); }\r\n\r\n.issue-list {\r\n  display: grid;\r\n  gap: 10px;\r\n  margin: 0;\r\n  padding: 0;\r\n  list-style: none;\r\n}\r\n\r\n.issue-list li {\r\n  display: grid;\r\n  grid-template-columns: minmax(160px, 1fr) auto;\r\n  gap: 4px 16px;\r\n  padding: 12px;\r\n}\r\n\r\n.issue-list li span { color: var(--report-review); font-weight: 800; }\r\n.issue-list li p { grid-column: 1 / -1; margin: 4px 0 0; }\r\n.issue-list li small { grid-column: 1 / -1; color: var(--report-muted); }\r\n.metadata { grid-template-columns: repeat(2, minmax(0, 1fr)); }\r\n\r\n@media (max-width: 760px) {\r\n  .report { width: min(100% - 20px, 1120px); padding-block: 20px 40px; }\r\n  .report__header,\r\n  .section__heading { align-items: flex-start; }\r\n  .report__header { flex-direction: column; }\r\n  .section__heading { display: block; }\r\n  .section__heading p { text-align: left; margin-top: 6px; }\r\n  .overview__grid { grid-template-columns: repeat(2, minmax(0, 1fr)); }\r\n  .category__grid { grid-template-columns: 1fr; }\r\n  .metadata { grid-template-columns: 1fr; }\r\n}\r\n\r\n@media (max-width: 480px) {\r\n  .overview__grid,\r\n  .overview__counts { grid-template-columns: 1fr; }\r\n  .overview__counts div { border-right: 0; border-bottom: 1px solid var(--report-line); }\r\n  .overview__counts div:last-child { border-bottom: 0; }\r\n  .finding__header { flex-wrap: wrap; }\r\n  details dl { grid-template-columns: 1fr; }\r\n  .issue-list li { grid-template-columns: 1fr; }\r\n}\r\n\r\n@media (prefers-reduced-motion: reduce) {\r\n  * { scroll-behavior: auto !important; transition: none !important; animation: none !important; }\r\n}\r\n';
function isRecord(value) {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}
function parseReportJson(text) {
  let value;
  try {
    value = JSON.parse(text);
  } catch {
    return null;
  }
  if (!isRecord(value)) return null;
  if (typeof value.schemaVersion !== "string") return null;
  if (typeof value.generatedAt !== "string") return null;
  if (!isRecord(value.application) || !isRecord(value.platform) || !isRecord(value.collector)) return null;
  if (!Array.isArray(value.observations) || !Array.isArray(value.findings)) return null;
  if (!isRecord(value.collection) || !isRecord(value.privacy)) return null;
  if (value.schemaVersion !== "1.2") return null;
  if (value.collectionStatus !== "complete" && value.collectionStatus !== "partial") return null;
  const observationStatuses = /* @__PURE__ */ new Set(["observed", "unknown", "unavailable", "unsupported", "permissionDenied"]);
  const findingStatuses = /* @__PURE__ */ new Set(["PASS", "WARN", "FAIL", "INFO", "UNKNOWN"]);
  const categories = /* @__PURE__ */ new Set(["network", "wireless", "device"]);
  const methods = /* @__PURE__ */ new Set(["api", "command", "heuristic", "derived"]);
  for (const observation of value.observations) {
    if (!isRecord(observation)) return null;
    if (!categories.has(String(observation.category))) return null;
    if (!observationStatuses.has(String(observation.status))) return null;
    if (!methods.has(String(observation.collectionMethod))) return null;
  }
  for (const finding of value.findings) {
    if (!isRecord(finding)) return null;
    if (!categories.has(String(finding.category))) return null;
    if (!findingStatuses.has(String(finding.status))) return null;
  }
  return value;
}
function safeText(value, fallback = "Not available") {
  if (typeof value === "string") return value.length > 0 ? value : fallback;
  if (typeof value === "number" || typeof value === "boolean") return String(value);
  if (value === null || value === void 0) return fallback;
  try {
    return JSON.stringify(value, null, 2) ?? fallback;
  } catch {
    return fallback;
  }
}
function formatValue(value) {
  if (value === null) return "null";
  if (typeof value === "string") return value;
  if (typeof value === "number" || typeof value === "boolean") return String(value);
  try {
    return JSON.stringify(value, null, 2) ?? "Not available";
  } catch {
    return "Not available";
  }
}
function formatDate(value) {
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return value;
  return new Intl.DateTimeFormat(void 0, {
    dateStyle: "medium",
    timeStyle: "long"
  }).format(date);
}
const findingStatusRank = {
  FAIL: 0,
  WARN: 1,
  UNKNOWN: 2,
  INFO: 3,
  PASS: 4
};
const recommendationRank = {
  high: 0,
  medium: 1,
  low: 2
};
function sortFindings(findings) {
  return [...findings].sort((left, right) => {
    const statusDifference = (findingStatusRank[left.status] ?? 99) - (findingStatusRank[right.status] ?? 99);
    if (statusDifference !== 0) return statusDifference;
    const priorityDifference = (recommendationRank[left.recommendationDetail?.priority] ?? 99) - (recommendationRank[right.recommendationDetail?.priority] ?? 99);
    if (priorityDifference !== 0) return priorityDifference;
    return left.title.localeCompare(right.title);
  });
}
function groupObservations(observations) {
  const groups = {
    network: [],
    wireless: [],
    device: []
  };
  for (const observation of observations) {
    if (observation.category in groups) {
      groups[observation.category].push(observation);
    }
  }
  return groups;
}
const sheet = new CSSStyleSheet();
sheet.replaceSync(styles);
function findingStatusLabel(status) {
  const labels = {
    FAIL: "Action needed",
    WARN: "Review",
    UNKNOWN: "Unknown",
    INFO: "Information",
    PASS: "Satisfied"
  };
  return labels[status] ?? "Unknown";
}
function findingCard(finding) {
  const status = findingStatusLabel(finding.status);
  const priority = finding.recommendationDetail?.priority;
  const recommendation = finding.recommendationDetail?.text || finding.recommendation || finding.evaluation?.userAction;
  return /* @__PURE__ */ d("article", { className: "finding finding--", "aria-labelledby": `finding-${finding.id}` }, /* @__PURE__ */ d("div", { className: "finding__header" }, /* @__PURE__ */ d("span", { className: `status status--${finding.status.toLowerCase()}` }, /* @__PURE__ */ d("span", { className: "status__marker", "aria-hidden": "true" }), status), priority ? /* @__PURE__ */ d("span", { className: `priority priority--${priority}` }, priority, " priority") : null), /* @__PURE__ */ d("h3", { id: `finding-${finding.id}`, className: "finding__title" }, safeText(finding.title)), /* @__PURE__ */ d("p", { className: "finding__description" }, safeText(finding.description)), finding.evaluation?.whyItMatters ? /* @__PURE__ */ d("p", { className: "finding__context" }, safeText(finding.evaluation.whyItMatters)) : null, recommendation ? /* @__PURE__ */ d("div", { className: "recommendation" }, /* @__PURE__ */ d("h4", null, "Recommended action"), /* @__PURE__ */ d("p", null, safeText(recommendation))) : null, /* @__PURE__ */ d("details", { className: "evidence" }, /* @__PURE__ */ d("summary", null, "Technical evidence"), /* @__PURE__ */ d("dl", null, /* @__PURE__ */ d("dt", null, "Finding"), /* @__PURE__ */ d("dd", null, safeText(finding.id)), /* @__PURE__ */ d("dt", null, "Observed"), /* @__PURE__ */ d("dd", null, safeText(finding.evaluation?.observed ?? formatValue(finding.observedValue))), /* @__PURE__ */ d("dt", null, "Verified by"), /* @__PURE__ */ d("dd", null, safeText(finding.evaluation?.verifiedBy ?? finding.evidenceSource)), /* @__PURE__ */ d("dt", null, "Conclusion"), /* @__PURE__ */ d("dd", null, safeText(finding.evaluation?.conclusion ?? finding.verification)), /* @__PURE__ */ d("dt", null, "Context"), /* @__PURE__ */ d("dd", null, safeText(finding.evaluation?.context ?? finding.implication)), /* @__PURE__ */ d("dt", null, "Observed value"), /* @__PURE__ */ d("dd", null, /* @__PURE__ */ d("pre", null, formatValue(finding.observedValue))), /* @__PURE__ */ d("dt", null, "Evidence source"), /* @__PURE__ */ d("dd", null, safeText(finding.evidence?.source ?? finding.evidenceSource)), /* @__PURE__ */ d("dt", null, "Collection method"), /* @__PURE__ */ d("dd", null, safeText(finding.evidence?.method)), /* @__PURE__ */ d("dt", null, "Observation IDs"), /* @__PURE__ */ d("dd", null, safeText(finding.evidence?.observationIds?.join(", "))))));
}
function observationRow(observation) {
  const unavailable = observation.status !== "observed";
  return /* @__PURE__ */ d("article", { className: `observation${unavailable ? " observation--limited" : ""}` }, /* @__PURE__ */ d("div", { className: "observation__heading" }, /* @__PURE__ */ d("h3", null, safeText(observation.id)), /* @__PURE__ */ d("span", { className: "observation__status" }, safeText(observation.status))), observation.status === "observed" ? /* @__PURE__ */ d("pre", { className: "observation__value" }, formatValue(observation.value)) : /* @__PURE__ */ d("p", null, safeText(observation.error, "Collection result is limited.")), /* @__PURE__ */ d("details", null, /* @__PURE__ */ d("summary", null, "Collection details"), /* @__PURE__ */ d("dl", null, /* @__PURE__ */ d("dt", null, "Source"), /* @__PURE__ */ d("dd", null, safeText(observation.source)), /* @__PURE__ */ d("dt", null, "Method"), /* @__PURE__ */ d("dd", null, safeText(observation.collectionMethod)), /* @__PURE__ */ d("dt", null, "Confidence"), /* @__PURE__ */ d("dd", null, safeText(observation.confidence)), /* @__PURE__ */ d("dt", null, "Verification"), /* @__PURE__ */ d("dd", null, safeText(observation.verification)), /* @__PURE__ */ d("dt", null, "Error code"), /* @__PURE__ */ d("dd", null, safeText(observation.errorCode, "None")), /* @__PURE__ */ d("dt", null, "Redacted fields"), /* @__PURE__ */ d("dd", null, safeText(observation.redactedFields?.join(", "), "None")))));
}
function categorySection(title, observations) {
  return /* @__PURE__ */ d("section", { className: "category", "aria-labelledby": `category-${title.toLowerCase()}` }, /* @__PURE__ */ d("h2", { id: `category-${title.toLowerCase()}` }, title), observations.length ? /* @__PURE__ */ d("div", { className: "category__grid" }, observations.map(observationRow)) : /* @__PURE__ */ d("p", { className: "empty-state" }, "No observations were collected for this category."));
}
function invalidReport() {
  return /* @__PURE__ */ d("main", { className: "report report--invalid", role: "main" }, /* @__PURE__ */ d("h1", null, "Report unavailable"), /* @__PURE__ */ d("p", null, "The embedded report data does not match a readable Kagong report contract."));
}
class KagongReport extends u {
  static get observedAttributes() {
    return ["report-data"];
  }
  constructor() {
    super([sheet]);
  }
  render() {
    if (!this.shadowRoot) return;
    const dataElement = document.getElementById("kagong-report-data");
    const reportText = this.getAttribute("report-data") ?? dataElement?.textContent ?? "";
    const report = parseReportJson(reportText);
    if (!report) {
      this.shadowRoot.replaceChildren(invalidReport());
      return;
    }
    const findings = sortFindings(report.findings);
    const groups = groupObservations(report.observations);
    const issues = [
      ...report.collection?.limitations ?? [],
      ...report.collection?.errors ?? []
    ];
    const findingCounts = {
      action: findings.filter((finding) => finding.status === "FAIL" || finding.status === "WARN").length,
      unknown: findings.filter((finding) => finding.status === "UNKNOWN" || finding.status === "INFO").length,
      satisfied: findings.filter((finding) => finding.status === "PASS").length
    };
    this.shadowRoot.replaceChildren(
      /* @__PURE__ */ d("main", { className: "report", role: "main" }, /* @__PURE__ */ d("header", { className: "report__header" }, /* @__PURE__ */ d("div", null, /* @__PURE__ */ d("p", { className: "eyebrow" }, "Kagong report"), /* @__PURE__ */ d("h1", null, "Connection overview")), /* @__PURE__ */ d("span", { className: `collection-status collection-status--${report.collectionStatus}` }, /* @__PURE__ */ d("span", { className: "status__marker", "aria-hidden": "true" }), "Collection ", safeText(report.collectionStatus))), /* @__PURE__ */ d("section", { className: "overview", "aria-labelledby": "overview-title" }, /* @__PURE__ */ d("h2", { id: "overview-title", className: "visually-hidden" }, "Overview summary"), /* @__PURE__ */ d("dl", { className: "overview__grid" }, /* @__PURE__ */ d("div", null, /* @__PURE__ */ d("dt", null, "Application"), /* @__PURE__ */ d("dd", null, safeText(report.application?.name), " ", safeText(report.application?.version))), /* @__PURE__ */ d("div", null, /* @__PURE__ */ d("dt", null, "Platform"), /* @__PURE__ */ d("dd", null, safeText(report.platform?.name), " ", safeText(report.platform?.version))), /* @__PURE__ */ d("div", null, /* @__PURE__ */ d("dt", null, "Collected"), /* @__PURE__ */ d("dd", null, formatDate(report.generatedAt))), /* @__PURE__ */ d("div", null, /* @__PURE__ */ d("dt", null, "Privilege"), /* @__PURE__ */ d("dd", null, report.collector?.isElevated ? "Elevated" : "Standard user"))), /* @__PURE__ */ d("div", { className: "overview__counts", "aria-label": "Finding summary" }, /* @__PURE__ */ d("div", null, /* @__PURE__ */ d("strong", null, findingCounts.action), /* @__PURE__ */ d("span", null, "action items")), /* @__PURE__ */ d("div", null, /* @__PURE__ */ d("strong", null, findingCounts.unknown), /* @__PURE__ */ d("span", null, "need verification")), /* @__PURE__ */ d("div", null, /* @__PURE__ */ d("strong", null, findingCounts.satisfied), /* @__PURE__ */ d("span", null, "satisfied checks")))), /* @__PURE__ */ d("section", { className: "section", "aria-labelledby": "findings-title" }, /* @__PURE__ */ d("div", { className: "section__heading" }, /* @__PURE__ */ d("h2", { id: "findings-title" }, "Security findings"), /* @__PURE__ */ d("p", null, "Ordered by significance. No overall security score is assigned.")), findings.length ? /* @__PURE__ */ d("div", { className: "findings" }, findings.map(findingCard)) : /* @__PURE__ */ d("p", { className: "empty-state" }, "No findings were included in this report.")), /* @__PURE__ */ d("section", { className: "section", "aria-labelledby": "observations-title" }, /* @__PURE__ */ d("div", { className: "section__heading" }, /* @__PURE__ */ d("h2", { id: "observations-title" }, "Observations"), /* @__PURE__ */ d("p", null, "Categorized collection results and their technical context.")), categorySection("Network", groups.network), categorySection("Wireless", groups.wireless), categorySection("Device", groups.device)), /* @__PURE__ */ d("section", { className: "section", "aria-labelledby": "limitations-title" }, /* @__PURE__ */ d("div", { className: "section__heading" }, /* @__PURE__ */ d("h2", { id: "limitations-title" }, "Collection limitations"), /* @__PURE__ */ d("p", null, "These boundaries explain which conclusions could not be verified.")), issues.length ? /* @__PURE__ */ d("ul", { className: "issue-list" }, issues.map((issue) => /* @__PURE__ */ d("li", null, /* @__PURE__ */ d("strong", null, safeText(issue.observationId)), /* @__PURE__ */ d("span", null, safeText(issue.kind)), /* @__PURE__ */ d("p", null, safeText(issue.message)), /* @__PURE__ */ d("small", null, safeText(issue.source), issue.code ? ` · ${safeText(issue.code)}` : "")))) : /* @__PURE__ */ d("p", { className: "empty-state" }, "No collection limitations or errors were reported.")), /* @__PURE__ */ d("section", { className: "section", "aria-labelledby": "metadata-title" }, /* @__PURE__ */ d("h2", { id: "metadata-title" }, "Report metadata"), /* @__PURE__ */ d("dl", { className: "metadata" }, /* @__PURE__ */ d("div", null, /* @__PURE__ */ d("dt", null, "Schema"), /* @__PURE__ */ d("dd", null, safeText(report.schemaVersion))), /* @__PURE__ */ d("div", null, /* @__PURE__ */ d("dt", null, "Collector"), /* @__PURE__ */ d("dd", null, safeText(report.collector?.name), " ", safeText(report.collector?.version))), /* @__PURE__ */ d("div", null, /* @__PURE__ */ d("dt", null, "Collection status"), /* @__PURE__ */ d("dd", null, safeText(report.collectionStatus))), /* @__PURE__ */ d("div", null, /* @__PURE__ */ d("dt", null, "Platform family"), /* @__PURE__ */ d("dd", null, safeText(report.platform?.family))), /* @__PURE__ */ d("div", null, /* @__PURE__ */ d("dt", null, "PowerShell"), /* @__PURE__ */ d("dd", null, safeText(report.platform?.powershell))), /* @__PURE__ */ d("div", null, /* @__PURE__ */ d("dt", null, "Privacy profile"), /* @__PURE__ */ d("dd", null, safeText(report.privacy?.profile))), /* @__PURE__ */ d("div", null, /* @__PURE__ */ d("dt", null, "Sensitive identifiers"), /* @__PURE__ */ d("dd", null, report.privacy?.containsSensitiveIdentifiers ? "Present" : "Not reported")), /* @__PURE__ */ d("div", null, /* @__PURE__ */ d("dt", null, "Redacted fields"), /* @__PURE__ */ d("dd", null, safeText(report.privacy?.redactedFields?.join(", "), "None"))))))
    );
  }
}
function auditErrorMessage(error) {
  if (error instanceof Error) return error.message;
  if (typeof error === "string" && error.length > 0) return error;
  return "The local audit could not be completed.";
}
function updateCheckErrorMessage(error) {
  if (error instanceof Error) return `Could not check for updates: ${error.message}`;
  if (typeof error === "string" && error.length > 0) return `Could not check for updates: ${error}`;
  return "Could not check for updates right now.";
}
function updatePromptMessage(currentVersion, nextVersion) {
  return `Kagong ${nextVersion} is available (current version: ${currentVersion}). Do you want to download and install it now?`;
}
J.register(L);
J.register(KagongReport);
const bridge = {
  async runAudit() {
    return invoke("run_audit");
  },
  async exportReport(report, path) {
    await invoke("export_report", { report, path });
  }
};
const stateElement = document.querySelector("#audit-state");
const stateTitle = document.querySelector("#audit-state-title");
const stateMessage = document.querySelector("#audit-state-message");
const reportElement = document.querySelector("#report");
const runButton = document.querySelector("#run-audit");
const exportButton = document.querySelector("#export-report");
const updateStatus = document.querySelector("#update-status");
let currentReport = null;
function requireElements() {
  if (!stateElement || !stateTitle || !stateMessage || !reportElement || !runButton || !exportButton || !updateStatus) {
    throw new Error("The Kagong application shell is incomplete.");
  }
}
function setButtonDisabled(button, disabled) {
  if (disabled) {
    button.setAttribute("disabled", "");
  } else {
    button.removeAttribute("disabled");
  }
}
function setUpdateStatus(message, isError = false) {
  requireElements();
  updateStatus.textContent = message;
  updateStatus.className = isError ? "app-bar__status app-bar__status--error" : "app-bar__status";
  updateStatus.hidden = message.length === 0;
}
function showRunning() {
  requireElements();
  stateElement.className = "audit-state";
  stateTitle.textContent = "Collecting local evidence";
  stateMessage.textContent = "Kagong is checking the current network and device configuration.";
  stateElement.hidden = false;
  reportElement.hidden = true;
  setButtonDisabled(runButton, true);
  setButtonDisabled(exportButton, true);
}
function showReport(report) {
  requireElements();
  reportElement.setAttribute("report-data", JSON.stringify(report));
  reportElement.hidden = false;
  stateElement.className = "audit-state audit-state--complete";
  stateTitle.textContent = "Local audit complete";
  stateMessage.textContent = "The report uses only evidence collected on this device.";
  stateElement.hidden = false;
  setButtonDisabled(runButton, false);
  setButtonDisabled(exportButton, false);
}
function showError(error) {
  requireElements();
  stateElement.className = "audit-state audit-state--error";
  stateTitle.textContent = "Audit unavailable";
  stateMessage.textContent = auditErrorMessage(error);
  stateElement.hidden = false;
  reportElement.hidden = true;
  setButtonDisabled(runButton, false);
  setButtonDisabled(exportButton, true);
}
async function runAudit() {
  showRunning();
  try {
    const value = await bridge.runAudit();
    const report = parseReportJson(JSON.stringify(value));
    if (!report) {
      throw new Error("The collector returned a report that does not match schema 1.2.");
    }
    currentReport = report;
    showReport(report);
  } catch (error) {
    currentReport = null;
    showError(error);
  }
}
async function exportReport() {
  if (!currentReport) return;
  setButtonDisabled(exportButton, true);
  try {
    const path = await save({
      title: "Export Kagong report",
      defaultPath: "kagong-report.html",
      filters: [{ name: "HTML report", extensions: ["html"] }]
    });
    if (!path) return;
    await bridge.exportReport(currentReport, path);
    stateTitle.textContent = "Report exported";
    stateMessage.textContent = "The portable HTML report was saved successfully.";
  } catch (error) {
    stateElement.className = "audit-state audit-state--error";
    stateTitle.textContent = "Export unavailable";
    stateMessage.textContent = auditErrorMessage(error);
    reportElement.hidden = false;
  } finally {
    setButtonDisabled(exportButton, currentReport === null);
  }
}
async function checkForUpdatesAtStartup() {
  setUpdateStatus("Checking for updates...");
  try {
    const update = await check();
    if (!update) {
      setUpdateStatus("App is up to date.");
      return;
    }
    setUpdateStatus(`Update ${update.version} is available.`);
    const installNow = await confirm(
      updatePromptMessage(update.currentVersion, update.version),
      {
        title: "Update available",
        kind: "info",
        okLabel: "Install now",
        cancelLabel: "Later"
      }
    );
    if (!installNow) {
      await update.close();
      setUpdateStatus(`Update ${update.version} is available. You can install it on a later launch.`);
      return;
    }
    setUpdateStatus(`Installing update ${update.version}...`);
    await update.downloadAndInstall();
  } catch (error) {
    setUpdateStatus(updateCheckErrorMessage(error), true);
  }
}
async function runStartupFlow() {
  try {
    await runAudit();
  } finally {
    await checkForUpdatesAtStartup();
  }
}
requireElements();
runButton.addEventListener("click", () => void runAudit());
exportButton.addEventListener("click", () => void exportReport());
void runStartupFlow();
