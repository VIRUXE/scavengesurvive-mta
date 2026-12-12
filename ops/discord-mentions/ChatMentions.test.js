"use strict";

const assert = require("node:assert/strict");
const test = require("node:test");
const { lookup, send } = require("./ChatMentions");

function fakeBot(...names) {
    const guild = {};
    const members = new Map(names.map((username, i) => {
        const id = String(100000000000000000n + BigInt(i));
        return [id, { id, user: { username } }];
    }));
    return { connected: true, guild, channel: { guild, members, send: data => data } };
}

function results(bot, query) {
    let packet;
    lookup(bot, { send: result => packet = result }, { request: "req:31", query });
    return packet;
}

function relay(bot, original, text = original) {
    return send(bot, { author: "Survivor", original, text }, value => value);
}

test("lookup returns six sorted usernames at most, never member IDs", () => {
    const bot = fakeBot("al_3", "al_2", "zed", "al.1", "other", "yuri", "amy");
    const packet = names => ({ type: "chat.members.results", payload: { request: "req:31", names } });
    assert.deepEqual(results(bot, ""), packet(["al.1", "al_2", "al_3", "amy", "other", "yuri"]));
    assert.deepEqual(results(bot, "AL"), packet(["al.1", "al_2", "al_3"]));
    assert.deepEqual(results(bot, "nope"), packet([]));
    for (const query of [1, {}, "*", "a".repeat(33)]) assert.equal(results(bot, query), undefined);
    bot.channel.guild = {};
    assert.deepEqual(results(bot, ""), packet([]));
});

test("lookup and delivery both check current membership and eligibility", async () => {
    const bot = fakeBot("bot", "pending", "partial", "dupe", "Dupe", "alice");
    const [robot, pending, partial, , , alice] = bot.channel.members.values();
    robot.user.bot = true;
    pending.pending = true;
    partial.partial = true;
    assert.deepEqual(results(bot, "").payload.names, ["alice"]);
    bot.channel.members.delete(alice.id);
    const msg = await relay(bot, "@discord:bot @discord:pending @discord:partial @discord:dupe @discord:alice");
    assert.deepEqual(msg.allowedMentions, { parse: [], users: [] });
});

test("only exact original tokens authorize a ping, including after translation", async () => {
    const bot = fakeBot("al_ice", "b.ob", "carl", "dana");
    const [a, b] = bot.channel.members.keys();
    const msg = await relay(bot, "Oi @discord:AL_ICE, @discord:b.ob.", "Hello @discord:al_ice! @discord:carl");
    assert.equal(msg.content, `**Survivor:** Hello <@${a}>! @discord:carl <@${b}>`);
    assert.deepEqual(msg.allowedMentions, { parse: [], users: [a, b] });
    const raw = await send(bot, {
        author: `<@${a}>`, original: "@discord:al_ice", text: `<@!${a}> <@${b}> <@&${b}> @here @everyone`,
        users: [b], allowedMentions: { parse: ["everyone"] },
    }, value => value);
    assert.deepEqual(raw.allowedMentions, { parse: [], users: [a] });
    assert.deepEqual(raw.content.match(/<@[^>]*>/g), [`<@${a}>`]);
});

test("ordinary names, embedded fragments, raw IDs and mass mentions cannot authorize a ping", async () => {
    const bot = fakeBot("sam", "everyone", "here");
    const text = "@sam mail@discord:sam @discord:samantha @discord:sam-other @discord:sam#1234 " +
        "@discord:<@100000000000000000> @discord:100000000000000000 @discord:everyone @discord:here @everyone @here";
    const msg = await relay(bot, text);
    assert.deepEqual(msg.allowedMentions, { parse: [], users: [] });
});

test("repeated tokens count once and at most three distinct members can be pinged", async () => {
    const bot = fakeBot("aa", "bb", "cc", "dd");
    const [a, b, c] = bot.channel.members.keys();
    const msg = await relay(bot, "@discord:aa @discord:aa @discord:bb @discord:cc @discord:dd");
    assert.deepEqual(msg.allowedMentions, { parse: [], users: [a, b, c] });
    assert.ok(msg.content.endsWith("@discord:dd"));
});
