/**
 * ChessStockfish — Zero-dependency Web Worker bridge for Stockfish 19 WASM
 * Licensed under GNU GPLv3 (see LICENSE and THIRD_PARTY_NOTICES.md).
 * Bridges Godot 4 Web exports (JavaScriptBridge) to nmrugg/stockfish.js (single-threaded lite WASM).
 */
(function () {
  "use strict";

  var worker = null;
  var workerBlobUrl = null;
  var ready = false;
  var errorMsg = "";
  var queue = [];
  var MAX_QUEUE = 4096;

  function revokeBlobUrl() {
    if (workerBlobUrl && typeof URL !== "undefined" && typeof URL.revokeObjectURL === "function") {
      try {
        URL.revokeObjectURL(workerBlobUrl);
      } catch (_e) {}
      workerBlobUrl = null;
    }
  }

  function createCrossBrowserWorker(workerUrl) {
    // Work around Firefox/Gecko truncating synthetic ReadableStream responses
    // passed into WebAssembly.instantiateStreaming() by stockfish.js v19.0.2,
    // and verify full Content-Length with retry + direct ArrayBuffer instantiation.
    if (
      typeof Blob !== "undefined" &&
      typeof URL !== "undefined" &&
      typeof URL.createObjectURL === "function" &&
      typeof window !== "undefined" &&
      window.location &&
      window.location.href
    ) {
      try {
        var absJsUrl = new URL(workerUrl, window.location.href).href;
        var absWasmUrl = new URL(workerUrl.replace(/\.js(?=[?#]|$)/i, ".wasm"), window.location.href).href;
        var bootstrap =
          "(function(){\n" +
          "  'use strict';\n" +
          "  var JS_URL = " + JSON.stringify(absJsUrl) + ";\n" +
          "  var WASM_URL = " + JSON.stringify(absWasmUrl) + ";\n" +
          "  var nativeFetch = self.fetch.bind(self);\n" +
          "  function fetchWasmBytes(attempt) {\n" +
          "    var opts = attempt > 0 ? { cache: 'no-store' } : undefined;\n" +
          "    return nativeFetch(WASM_URL, opts).then(function(resp) {\n" +
          "      if (!resp.ok) {\n" +
          "        throw new Error('HTTP ' + resp.status + ': ' + resp.statusText + ' (' + WASM_URL + ')');\n" +
          "      }\n" +
          "      var expected = parseInt(resp.headers.get('content-length') || '0', 10);\n" +
          "      var encoding = (resp.headers.get('content-encoding') || '').trim().toLowerCase();\n" +
          "      var isEncoded = encoding !== '' && encoding !== 'identity';\n" +
          "      return resp.arrayBuffer().then(function(buf) {\n" +
          "        var bytes = buf && buf.byteLength >= 8 ? new Uint8Array(buf, 0, 4) : null;\n" +
          "        var hasWasmMagic = !!bytes && bytes[0] === 0x00 && bytes[1] === 0x61 && bytes[2] === 0x73 && bytes[3] === 0x6d;\n" +
          "        var sizeMismatch = !isEncoded && expected > 0 && buf.byteLength !== expected;\n" +
          "        if (!hasWasmMagic || sizeMismatch) {\n" +
          "          if (attempt < 2) {\n" +
          "            return fetchWasmBytes(attempt + 1);\n" +
          "          }\n" +
          "          throw new Error('Invalid or truncated WASM download: got ' + (buf ? buf.byteLength : 0) + ' bytes' + (sizeMismatch ? (' of ' + expected) : ''));\n" +
          "        }\n" +
          "        return buf;\n" +
          "      });\n" +
          "    });\n" +
          "  }\n" +
          "  var wasmBytesPromise = null;\n" +
          "  var wasmIntercepted = false;\n" +
          "  self.fetch = function(input, init) {\n" +
          "    var reqUrl = typeof input === 'string' ? input : (input && input.url ? String(input.url) : '');\n" +
          "    var isWasmReq = /\\.wasm(?:[?#]|$)/i.test(reqUrl) || reqUrl === WASM_URL;\n" +
          "    if (!wasmIntercepted && isWasmReq) {\n" +
          "      wasmIntercepted = true;\n" +
          "      wasmBytesPromise = fetchWasmBytes(0);\n" +
          "      var empty = new ReadableStream({ start: function(c) { c.close(); } });\n" +
          "      return Promise.resolve(new Response(empty, {\n" +
          "        status: 200,\n" +
          "        statusText: 'OK',\n" +
          "        headers: { 'Content-Type': 'application/wasm' }\n" +
          "      }));\n" +
          "    }\n" +
          "    return nativeFetch(input, init);\n" +
          "  };\n" +
          "  var nativeInstantiateStreaming =\n" +
          "    typeof WebAssembly !== 'undefined' && typeof WebAssembly.instantiateStreaming === 'function'\n" +
          "      ? WebAssembly.instantiateStreaming.bind(WebAssembly)\n" +
          "      : null;\n" +
          "  if (typeof WebAssembly !== 'undefined') {\n" +
          "    WebAssembly.instantiateStreaming = function(source, importObject) {\n" +
          "      if (wasmBytesPromise) {\n" +
          "        var p = wasmBytesPromise;\n" +
          "        wasmBytesPromise = null;\n" +
          "        return p.then(function(buf) {\n" +
          "          return WebAssembly.instantiate(buf, importObject);\n" +
          "        });\n" +
          "      }\n" +
          "      if (nativeInstantiateStreaming) {\n" +
          "        return nativeInstantiateStreaming(source, importObject);\n" +
          "      }\n" +
          "      return Promise.resolve(source)\n" +
          "        .then(function(r) { return r.arrayBuffer(); })\n" +
          "        .then(function(buf) { return WebAssembly.instantiate(buf, importObject); });\n" +
          "    };\n" +
          "  }\n" +
          "  importScripts(JS_URL);\n" +
          "})();\n";
        var blob = new Blob([bootstrap], { type: "application/javascript" });
        workerBlobUrl = URL.createObjectURL(blob);
        return new Worker(workerBlobUrl);
      } catch (_e) {
        revokeBlobUrl();
      }
    }
    return new Worker(workerUrl);
  }

  function init(workerUrl) {
    if (worker) {
      return true;
    }
    errorMsg = "";
    var url = workerUrl || "stockfish-19-lite-single.js";
    try {
      worker = createCrossBrowserWorker(url);
      worker.onmessage = function (ev) {
        var line = typeof ev.data === "string" ? ev.data : String(ev.data || "");
        if (line === "uciok") {
          ready = true;
          revokeBlobUrl();
        }
        var isControl =
          line === "uciok" ||
          line === "readyok" ||
          line.indexOf("bestmove ") === 0 ||
          line.indexOf("id name ") === 0;
        if (queue.length >= MAX_QUEUE) {
          if (isControl) {
            // Evict oldest non-control info line so critical UCI responses are never dropped
            var evicted = false;
            for (var i = 0; i < queue.length; i++) {
              if (queue[i].indexOf("info ") === 0) {
                queue.splice(i, 1);
                evicted = true;
                break;
              }
            }
            if (!evicted) {
              queue.shift();
            }
            queue.push(line);
          }
        } else {
          queue.push(line);
        }
      };
      worker.onerror = function (err) {
        errorMsg = (err && err.message) ? err.message : "Stockfish worker failed to load";
        ready = false;
        revokeBlobUrl();
        try {
          if (worker) {
            worker.terminate();
          }
        } catch (_e) {}
        worker = null;
      };
      worker.postMessage("uci");
      return true;
    } catch (e) {
      errorMsg = String(e || "Worker initialization failed");
      revokeBlobUrl();
      worker = null;
      ready = false;
      return false;
    }
  }

  function send(cmd) {
    if (!worker) {
      init();
    }
    if (worker) {
      worker.postMessage(String(cmd));
      return true;
    }
    return false;
  }

  function drain() {
    if (queue.length === 0) {
      return "[]";
    }
    var out = JSON.stringify(queue);
    queue.length = 0;
    return out;
  }

  function isReady() {
    return ready;
  }

  function hasError() {
    return errorMsg;
  }

  function shutdown() {
    revokeBlobUrl();
    queue.length = 0;
    errorMsg = "";
    if (worker) {
      try {
        worker.postMessage("quit");
        worker.terminate();
      } catch (_e) {}
      worker = null;
      ready = false;
    }
  }

  window.ChessStockfish = {
    init: init,
    send: send,
    drain: drain,
    isReady: isReady,
    hasError: hasError,
    shutdown: shutdown
  };

  // Pre-warm the Stockfish 19 WASM worker while Godot boots
  if (typeof Worker !== "undefined") {
    init("stockfish-19-lite-single.js");
  }
})();
