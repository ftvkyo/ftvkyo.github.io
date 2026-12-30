// Adds to the picture viewers: steps between pictures, and zooming by gesture

const opened = () => document.querySelector(".viewer:popover-open");


///////////
// Steps //
///////////

// Those in a closed <details> would not show up
const viewers = () => [...document.querySelectorAll(".viewer")].filter(
    viewer => viewer.closest("figure").checkVisibility?.() ?? true
);

function neighbour(viewer, by) {
    const all = viewers();
    return all[all.indexOf(viewer) + by];
}

function step(by) {
    const to = neighbour(opened(), by);
    if (!to) return;
    // Hides the one that is open, too
    to.showPopover();
    prepare(to);
    to.closest("figure").scrollIntoView({ block: "center", behavior: "instant" });
    // Stays on close when this button is disabled
    to.querySelector(by < 0 ? ".previous" : ".next").focus();
}


//////////
// Zoom //
//////////

// The picture gets wider in a frame that scrolls, so moving around stays with the browser

function reset(viewer) {
    viewer.querySelector("input").checked = false;
    viewer.querySelector("img").style.width = "";
}

// Keeps the point (x, y) of the window in its place
function zoom(factor, x, y) {
    const viewer = opened();
    const [frame, box, img] = [".frame", "input", "img"].map(part => viewer.querySelector(part));
    const before = img.getBoundingClientRect();
    reset(viewer);
    const fit = img.getBoundingClientRect().width;
    const width = Math.min(before.width * factor, Math.max(fit * 4, img.naturalWidth * 2));

    if (width <= fit * 1.01) return;
    box.checked = true;
    img.style.width = `${width}px`;
    const after = img.getBoundingClientRect();
    frame.scrollLeft += after.left - x + (x - before.left) / before.width * after.width;
    frame.scrollTop += after.top - y + (y - before.top) / before.height * after.height;
}

function click(event) {
    event.preventDefault();
    const { currentTarget: img, clientX, clientY } = event;
    if (img.previousElementSibling.checked) reset(opened());
    else zoom(Math.max(2, img.naturalWidth / img.width), clientX, clientY);
}

// A pinch on a trackpad comes as a wheel with Ctrl
function wheel(event) {
    if (!event.ctrlKey) return;
    event.preventDefault();
    zoom(Math.exp(-event.deltaY / 100), event.clientX, event.clientY);
}

let pinch;

function touch(event) {
    if (event.touches.length !== 2) return pinch = null;
    event.preventDefault();
    const [a, b] = event.touches;
    const now = {
        x: (a.clientX + b.clientX) / 2,
        y: (a.clientY + b.clientY) / 2,
        apart: Math.hypot(a.clientX - b.clientX, a.clientY - b.clientY),
    };
    if (pinch) {
        zoom(now.apart / pinch.apart, now.x, now.y);
        event.currentTarget.querySelector(".frame").scrollBy(pinch.x - now.x, pinch.y - now.y);
    }
    pinch = now;
}


////////////
// Events //
////////////

function prepare(viewer) {
    viewer.classList.add("scripted");
    viewer.querySelector(".previous").disabled = !neighbour(viewer, -1);
    viewer.querySelector(".next").disabled = !neighbour(viewer, 1);
    // Adding the same function again does nothing
    viewer.querySelector("img").addEventListener("click", click);
    viewer.addEventListener("wheel", wheel, { passive: false });
    viewer.addEventListener("touchmove", touch, { passive: false });
    viewer.addEventListener("touchend", touch);
}

// These do not bubble
document.addEventListener("toggle", ({ target: viewer, newState }) => {
    if (!viewer.matches(".viewer")) return;

    if (newState === "closed") {
        reset(viewer);
        // The browser would go back to a button of the picture before this one
        if (!opened()) viewer.closest("figure").querySelector(".view").focus({ preventScroll: true });
        return;
    }

    prepare(viewer);
}, true);

document.addEventListener("click", ({ target }) => {
    if (target.matches(".viewer .previous")) step(-1);
    if (target.matches(".viewer .next")) step(1);
});

document.addEventListener("keydown", event => {
    const viewer = opened();
    if (!viewer || event.ctrlKey || event.metaKey || event.altKey) return;
    const zoomed = viewer.querySelector("input").checked;
    const centre = [innerWidth / 2, innerHeight / 2];
    if (event.key === "ArrowLeft" && !zoomed) step(-1);
    else if (event.key === "ArrowRight" && !zoomed) step(1);
    else if (event.key === "+" || event.key === "=") zoom(1.5, ...centre);
    else if (event.key === "-") zoom(1 / 1.5, ...centre);
    else if (event.key === "0") reset(viewer);
    else return;
    event.preventDefault();
});

// Turning a phone changes what fits
addEventListener("resize", () => opened() && reset(opened()));
