"use strict";

// The relay's RoleGreeter already warms the guild cache. discord.js filters
// channel.members by ViewChannel, including the channel's permission overrides.
function directory(bot) {
    const users = new Map();
    if (!bot.connected || !bot.guild || bot.channel?.guild !== bot.guild)
        return users;
    for (const member of bot.channel.members.values()) {
        if (member.partial || member.pending || !member.user || member.user.bot || member.user.system)
            continue;
        const name = member.user.username.toLowerCase();
        if (!/^[a-z0-9_.]{2,32}$/.test(name) || name === "everyone" || name === "here")
            continue;
        // Never guess between duplicate names, even during an account migration.
        users.set(name, users.has(name) ? null : member.id);
    }
    return users;
}

function lookup(bot, session, { query, request }) {
    if (typeof request !== "string" || !request || request.length > 128 ||
        typeof query !== "string" || !/^[a-z0-9_.]{0,32}$/i.test(query))
        return;
    const prefix = query.toLowerCase();
    const users = directory(bot);
    const names = [...users.keys()].filter(name => users.get(name) && name.startsWith(prefix)).sort().slice(0, 6);
    session.send({ type: "chat.members.results", payload: { request, names } });
}

const TOKEN = /(?<![^\s("'“‘])@discord:([a-z0-9_.]{2,32})\.*(?=$|[\s,!?;:)"'”’…])/gi;

// A period can belong to a username. Prefer an exact member over sentence punctuation.
function resolve(users, token) {
    const name = token.toLowerCase();
    return users.has(name) ? name : name.replace(/\.+$/, "");
}

async function send(bot, payload, escape) {
    if (!bot.connected || !bot.channel)
        throw new Error("Discord chat unavailable");
    const recipients = new Map();
    const matches = payload.original.matchAll(TOKEN);
    let users;
    for (const [, token] of matches) {
        users ??= directory(bot);
        const name = resolve(users, token);
        if (users.get(name))
            recipients.set(name, users.get(name));
        if (recipients.size === 3) break;
    }

    // Neutralize raw Discord tags before generating any. The translator can
    // move or omit a token but only the player's original can add a recipient.
    const plain = value => String(value).replace(/<@/g, "<\u200b@");
    const remaining = new Map(recipients);
    let text = plain(payload.text);
    if (recipients.size) {
        text = text.replace(TOKEN, (match, token) => {
            const name = resolve(users, token);
            const id = recipients.get(name);
            if (!id) return match;
            remaining.delete(name);
            return `<@${id}>` + match.slice("@discord:".length + name.length);
        });
        for (const id of remaining.values())
            text += ` <@${id}>`;
    }
    return bot.channel.send({
        content: `**${escape(plain(payload.author))}:** ${escape(text)}`,
        allowedMentions: { parse: [], users: [...recipients.values()] },
    });
}

module.exports = { lookup, send };
