// tmux-style prefix. ctrl-a (bound in keys.json to mod.open:tmux-prefix) opens this
// small popup, which waits for as long as you like for the next key, like tmux.
// Esc or a click elsewhere cancels.
//   h j k l   move focus          % "   split right / down       z   zoom
//   { }       swap with prev/next pane                            /  ?   search the terminal
//   [         scroll mode (below)  ]   paste                      a / ctrl-a   send a literal ctrl-a
// Scroll mode keeps the popup open: j k / arrows line, ctrl-u ctrl-d half page,
// ctrl-b ctrl-f / PgUp PgDn page, g G top/bottom, / ? search, q Esc Enter leave.
import { View, div } from "gpui-kit";
import { h_flex } from "gpui-base";
import { run, props, closeOverlay, theme, panes, focused } from "herdr";

// key -> [command, args]. "swap" and "scroll" are handled in code; null = literal ctrl-a.
const MAP = {
  h: ["pane.go", { direction: "left" }],
  j: ["pane.go", { direction: "down" }],
  k: ["pane.go", { direction: "up" }],
  l: ["pane.go", { direction: "right" }],
  '"': ["pane.split", { direction: "down" }],
  "%": ["pane.split", { direction: "right" }],
  "{": ["swap", -1],
  "}": ["swap", 1],
  z: ["pane.zoom", {}],
  "/": ["terminal.search", {}],
  "?": ["terminal.search", {}],
  "]": ["terminal.paste", {}],
  "[": ["scroll", null],
  g: ["edge", "top"],
  G: ["edge", "bottom"],
  a: [null, null],
};
const HINT = [["h j k l", "move"], ["g G", "top/end"], ['% "', "split"], ["{ }", "swap"], ["z", "zoom"], ["/", "search"], ["[", "scroll"], ["]", "paste"], ["a", "ctrl-a"]];
const ALT_HINT = [["j k ^u ^d", "PgUp/PgDn to app"], ["g G", "top/end"], ["/", "search"], ["q", "exit"]];
const SCROLL_HINT = [["j k ↑ ↓", "line"], ["^u ^d", "half page"], ["^b ^f", "page"], ["g G", "top/end"], ["/", "search"], ["q", "exit"]];

// panes().scroll is null on the alternate screen (Claude Code, vim, less): no Herdr history there.
const isAlt = (f) => panes().find((p) => p.pane === f?.pane)?.scroll === null;

export default class TmuxPrefix extends View {
  init(_props, cx) {
    this.mode = "prefix";
    // The terminal the keys were meant for; the popup itself isn't one.
    this.term = focused()?.terminal ?? undefined;
    this.handle = cx.focus_handle();
    this.handle.focus();
    cx.timer.after(150, () => this.handle.focus());
  }

  close() { closeOverlay(props().overlay); }

  key(e, cx) {
    const m = e.modifiers ?? {};
    if (e.key === "escape") { this.close(); cx.stop_propagation(); return; }
    if (this.mode === "scroll") return this.scrollKey(e, m, cx);
    let k = e.key_char && e.key_char.length === 1 ? e.key_char : e.key;
    // ctrl-a again behaves like tmux's send-prefix.
    if (m.control && e.key === "a") k = "a";
    else if (m.control || m.platform || m.alt) return;
    const hit = MAP[k];
    if (!hit) return;
    cx.stop_propagation();
    if (hit[0] === "scroll") {
      this.alt = isAlt(focused());
      this.mode = "scroll"; cx.notify(); return;
    }
    const f = focused();
    this.close();
    if (hit[0] === "swap") this.swap(f, hit[1]);
    else if (hit[0] === "edge") this.edge(f, hit[1]);
    else if (hit[0]) run(hit[0], hit[1]);
    else run("terminal.send_key", { keys: "ctrl-a" });
  }

  scrollKey(e, m, cx) {
    const ch = e.key_char && e.key_char.length === 1 ? e.key_char : e.key;
    const scroll = (a) => run("terminal.scroll", { ...a, ...(this.term ? { terminal: this.term } : {}) });
    cx.stop_propagation();
    if (m.platform || m.alt) return;
    if (this.alt) return this.altScrollKey(e, m, ch);
    if (m.control) {
      if (e.key === "u") scroll({ pages: -0.5 });
      else if (e.key === "d") scroll({ pages: 0.5 });
      else if (e.key === "b") scroll({ pages: -1 });
      else if (e.key === "f") scroll({ pages: 1 });
      else if (e.key === "y") scroll({ lines: -1 });
      else if (e.key === "e") scroll({ lines: 1 });
      return;
    }
    if (e.key === "up" || ch === "k") scroll({ lines: -1 });
    else if (e.key === "down" || ch === "j") scroll({ lines: 1 });
    else if (e.key === "pageup") scroll({ pages: -1 });
    else if (e.key === "pagedown" || e.key === "space") scroll({ pages: 1 });
    else if (e.key === "home" || ch === "g") scroll({ to: "top" });
    else if (e.key === "end" || ch === "G") scroll({ to: "bottom" });
    else if (ch === "/" || ch === "?") { this.close(); run("terminal.search", {}); }
    else if (ch === "q" || e.key === "enter") this.close();
  }

  // g / G straight after ctrl-a: jump to the top or the end without entering scroll mode.
  edge(f, where) {
    if (isAlt(f)) run("terminal.send_key", { keys: where === "top" ? "ctrl-home" : "ctrl-end", ...(f?.terminal ? { terminal: f.terminal } : {}) });
    else run("terminal.scroll", { to: where, ...(f?.terminal ? { terminal: f.terminal } : {}) });
  }

  // On the alternate screen Herdr has no history to scroll, so hand paging to the program itself.
  altScrollKey(e, m, ch) {
    const send = (keys) => run("terminal.send_key", { keys, ...(this.term ? { terminal: this.term } : {}) });
    const up = m.control ? ["u", "b"].includes(e.key) : (e.key === "up" || e.key === "pageup" || ch === "k");
    const down = m.control ? ["d", "f"].includes(e.key) : (e.key === "down" || e.key === "pagedown" || e.key === "space" || ch === "j");
    if (up) send("pageup");
    else if (down) send("pagedown");
    else if (m.control) return;
    else if (e.key === "home" || ch === "g") send("ctrl-home");
    else if (e.key === "end" || ch === "G") send("ctrl-end");
    else if (ch === "/" || ch === "?") { this.close(); run("terminal.search", {}); }
    else if (ch === "q" || e.key === "enter") this.close();
  }

  // tmux's { and }: trade places with the previous/next pane in this tab; layout unchanged.
  // Focus stays with the pane you moved, as in tmux.
  swap(f, step) {
    if (!f?.pane) return;
    const list = panes().filter((p) => p.tab === f.tab);
    const i = list.findIndex((p) => p.pane === f.pane);
    if (i < 0 || list.length < 2) return;
    const target = list[(i + step + list.length) % list.length];
    run("pane.swap", { pane: f.pane, target: target.pane });
  }

  render() {
    const t = theme();
    const scroll = this.mode === "scroll";
    return h_flex().id("tmux-prefix").track_focus(this.handle).on_key_down((e, cx) => this.key(e, cx))
      .size_full().px(12).gap(14).items_center().justify_center().bg(t.popover).text_color(t.foreground).text_size(12)
      .when(scroll, (el) => el.child(div().text_color(t.accent).font_semibold().child(this.alt ? "SCROLL (app)" : "SCROLL")))
      .children((scroll ? (this.alt ? ALT_HINT : SCROLL_HINT) : HINT).map(([k, label]) =>
        h_flex().gap(5).items_center()
          .child(div().px(5).py(1).rounded(4).bg(t.raised).text_color(t.accent).font_semibold().child(k))
          .child(div().text_color(t.dim).child(label))));
  }
}
