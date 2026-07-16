// app.js — Wasm を読み込み、Scheme から呼ばれる JS 関数を渡すだけの薄い層。
//
// ここにある関数は「ブラウザの能力を Scheme に貸し出す」ためのもの。
// user_imports の { 名前空間: { フィールド名: 関数 } } という形が、
// src/dom.scm の (define-foreign ... "名前空間" "フィールド名" ...) と対応する。

window.addEventListener("load", async () => {
  try {
    await Scheme.load_main("main.wasm", {
      reflect_wasm_dir: ".", // reflect.wasm / wtf8.wasm と同じ場所
      user_imports: {
        document: {
          getElementById: (id) => document.getElementById(id),
          createElement: (tag) => document.createElement(tag),
        },
        element: {
          setTextContent: (el, text) => { el.textContent = text; },
          appendChild: (parent, child) => parent.appendChild(child),
          getValue: (el) => el.value,
          setValue: (el, value) => { el.value = value; },
          // f は Scheme 手続きが変換された、そのまま呼べる JS 関数
          addEventListener: (el, type, f) => el.addEventListener(type, f),
        },
      },
    });
  } catch (e) {
    console.error(e);
    if (e instanceof WebAssembly.CompileError) {
      document.getElementById("wasm-error").hidden = false;
    }
  }
});
