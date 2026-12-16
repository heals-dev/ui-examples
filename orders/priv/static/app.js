import { connect } from "/heals-ui.js";

const $ = (id) => document.getElementById(id);
const me = await (await fetch("/me")).json();
$("who").textContent = me.teams.length ? `${me.user} (${me.teams.join(", ")})` : me.user;

const say = (t) => { $("status").textContent = t; };
const url = `${location.protocol === "https:" ? "wss" : "ws"}://${location.host}/ui`;
const ui = connect({
  url,
  root: $("page"),
  onPending: (c) => say(`Change #${c.id} waits for the owner.`),
  onError: (e) => say(`Not applied: ${e.message}`),
});

function remember(change, request) {
  const li = document.createElement("li");
  li.textContent = `#${change.id} ${request} (${change.audience}, ${change.lifetime}) `;
  if (change.audience === "me" && change.state === "applied") {
    const b = document.createElement("button");
    b.textContent = "undo";
    b.addEventListener("click", async () => {
      try { await ui.undo(change.id); li.remove(); } catch (e) { say(e.message); }
    });
    li.append(b);
  }
  $("mine").prepend(li);
}

$("ask").addEventListener("submit", async (ev) => {
  ev.preventDefault();
  const request = $("request").value;
  const audience = $("audience").value;
  say("Asking…");
  try {
    const change = await ui.ask(request, {
      audience,
      scope: audience === "team" ? me.teams[0] : undefined,
      lifetime: $("lifetime").value,
    });
    if (change.state === "applied") say(`Done: #${change.id}.`);
    remember(change, request);
    $("request").value = "";
  } catch (e) {
    say(`Couldn't: ${e.message}`);
  }
});
