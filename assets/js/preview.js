// Only in `hugo server`: shows changes in place, and mistakes above the last good page

let last;
const banner = document.createElement("div");
banner.className = "problem banner";


/////////////
// Changes //
/////////////

const blocks = node => [...node.childNodes].filter(
    child => child.nodeType === Node.ELEMENT_NODE || child.nodeType === Node.TEXT_NODE && child.data.trim()
);

// Whether a change can be looked for inside, which keeps `<details>` open and marks less
const sameContainer = (a, b) =>
    a.matches?.("details, aside, ul, ol") && a.cloneNode().isEqualNode(b.cloneNode());

// Makes `shown`, which came from `before`, look like `after`, and returns the new blocks.
// Comparing with `before` leaves alone what the reader or a script did to `shown`.
function swap(shown, before, after) {
    const [live, old] = [blocks(shown), blocks(before)];
    if (live.length !== old.length) location.reload();

    const changed = [];
    let start = 0;
    let fresh = [];

    for (const block of [...blocks(after), null]) {
        const same = block ? old.findIndex((node, i) => i >= start && node.isEqualNode(block)) : old.length;
        if (same < 0) {
            fresh.push(block);
            continue;
        }

        if (fresh.length === 1 && same - start === 1 && sameContainer(old[start], fresh[0])) {
            changed.push(...swap(live[start], old[start], fresh[0]));
        } else {
            fresh = fresh.map(node => document.importNode(node, true));
            live.slice(start, same).forEach(node => node.remove());
            fresh.forEach(node => shown.insertBefore(node, live[same] ?? null));
            changed.push(...fresh.filter(node => node.nodeType === Node.ELEMENT_NODE));
        }
        start = same + 1;
        fresh = [];
    }
    return changed;
}

function show(page) {
    const around = page => ["head", "header", "footer"].map(part => page.querySelector(part).outerHTML).join();
    const [before, after] = [last, page].map(page => page.querySelector("main"));
    // A script only runs when the page loads
    if (around(last) !== around(page) || before.innerHTML !== after.innerHTML && after.querySelector("script")) {
        return location.reload();
    }

    const changed = swap(document.querySelector("main"), before, after);
    changed.forEach(node => node.classList.add("changed"));

    // The contents and the reading time only follow a change further down
    const first = changed.find(node => !node.closest(".metadata, #TableOfContents"));
    if (first) {
        const { top, bottom } = first.getBoundingClientRect();
        if (bottom < 0 || top > innerHeight) first.scrollIntoView({ block: "center" });
    }
}


//////////////
// Mistakes //
//////////////

// Hugo's message is a chain of places and reasons: the last ones are the closest to the mistake
function explain(page) {
    const text = page.querySelector(".error").textContent.trim();
    const places = [...text.matchAll(/"([^"\s]+:\d+:\d+)": /g)].map(match => match[1]);
    const place = places.findLast(place => place.includes(".md:")) ?? places.at(-1) ?? "";
    // For front matter, Hugo repeats its first lines with other numbers
    const reason = text.split(/"[^"\s]+:\d+:\d+": /).at(-1).replace(/^\[\d+:\d+\] (.*)[^]*/, "$1");
    const lines = [...page.querySelectorAll(".filename")].find(name => place && name.textContent.includes(place));

    const [strong, code] = ["strong", "code"].map(tag => document.createElement(tag));
    strong.textContent = reason;
    code.textContent = place;
    warn(strong, document.createElement("br"), code, ...lines ? [document.importNode(lines.nextElementSibling, true)] : []);
}

function warn(...message) {
    const next = banner.cloneNode();
    next.append(...message);
    if (!next.isEqualNode(banner)) banner.replaceChildren(...next.childNodes);
    if (!banner.isConnected) document.body.prepend(banner);
}


////////////
// Server //
////////////

async function update() {
    let response;
    try {
        response = await fetch(location.pathname, { cache: "no-store" });
    } catch {
        // A mistake stays on screen while Hugo starts again
        if (!banner.isConnected) warn("Hugo is not running, or is starting again");
        return;
    }

    const page = new DOMParser().parseFromString(await response.text(), "text/html");
    if (response.status === 500) return explain(page);
    if (banner.isConnected) {
        banner.remove();
        // LiveReload does not say that a stylesheet is right again
        for (const link of document.querySelectorAll("link[rel=stylesheet]")) {
            link.href = `${link.href.split("?")[0]}?${Date.now()}`;
        }
    }
    if (last) show(page);
    last = page;
}

// One at a time
let queue = update();
const enqueue = () => queue = queue.then(update, update);

// LiveReload finds its plugins by this prefix
window.LiveReloadPluginPreview = class {
    static identifier = "preview";
    static version = "1";

    reload(path) {
        const page = path.split("__hugo_navigate")[1];
        if (path.endsWith(".css") || page && page !== location.pathname) return false;
        enqueue();
        return true;
    }
};

// LiveReload waits longer and longer for a server that went away
let polling;
document.addEventListener("LiveReloadDisconnect", () => {
    clearInterval(polling);
    polling = setInterval(enqueue, 200);
});
document.addEventListener("LiveReloadConnect", () => {
    clearInterval(polling);
    enqueue();
});


///////////
// Emacs //
///////////

// Alt+click on a block opens the post there
const { editor, file } = document.currentScript.dataset;
document.addEventListener("click", async event => {
    const block = event.target.closest("main :is(p, li, h1, h2, h3, h4, h5, h6, pre, td, summary, figcaption)");
    if (!event.altKey || !block || !file) return;
    event.preventDefault();
    const body = JSON.stringify([file, block.textContent]);
    const problem = await (await fetch(editor, { method: "POST", body })).text();
    if (problem) warn(problem);
});
