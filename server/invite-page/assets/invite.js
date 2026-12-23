(function () {
  // Everything after # is secret. It stays in the browser: nothing here logs it or sends it.
  var SCHEME = "chamchat:";
  function lang(l) {
    document.documentElement.lang = l;
    document.documentElement.dir = l === "ar" ? "rtl" : "ltr";
    document.querySelectorAll("[data-l]").forEach(function (e) { e.hidden = e.dataset.l !== l; });
    document.title = document.querySelector("h1 [data-l=" + l + "]").textContent;
  }
  var ls = navigator.languages || [navigator.language || "ar"];
  lang(ls.some(function (l) { return /^ar/i.test(l); }) || !/^en/i.test(ls[0]) ? "ar" : "en");
  document.querySelectorAll("[data-to]").forEach(function (b) {
    b.addEventListener("click", function () { lang(b.dataset.to); });
  });
  var invite = document.getElementById("invite");
  if (!invite) return;
  function show() {
    var action = location.pathname.split("/").filter(Boolean).pop() || "";
    var hash = location.hash, host = location.hostname, ok = hash.length > 1;
    invite.hidden = !ok;
    document.getElementById("broken").hidden = ok;
    if (!ok) return;
    var link = "https://" + location.host + "/" + action + location.search + hash;
    // Short links leave out the server name, so the app needs it added
    var h = action.length > 1 ? hash
      : hash.indexOf("?") < 0 ? hash + "?h=" + host
      : !/[?&]h=/.test(hash) ? hash + "&h=" + host
      : hash.replace(/([?&])h=([^&]+)/, "$1h=" + host + ",$2");
    document.getElementById("open").href = SCHEME + "/" + action + h;
    QRCode.toCanvas(document.getElementById("qr"), link, { errorCorrectionLevel: "M", margin: 1, color: { dark: "#10221A" } }, function () {});
    document.getElementById("copy").onclick = function () {
      navigator.clipboard.writeText(link).then(function () {
        document.querySelectorAll("#copy [data-l]").forEach(function (e) { e.textContent = e.dataset.done; });
      });
    };
  }
  show();
  addEventListener("hashchange", show);
})();
