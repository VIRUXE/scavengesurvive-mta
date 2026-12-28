"use strict";
// /screenshot <player>: what an online player sees, for staff, in the staff channel only. The game (staff/server/
// discordshots.lua in the game repo) takes the picture and leaves it as a file on this machine: a JPEG does not fit
// through the relay's socket, which does not put split lines back together.
// Relay -> game: shot.take { id, player, actor, actorId }, shot.players { id, query }.
// Game -> relay: shot.result { id, ok, name, error }, shot.names { id, names }.
const crypto = require("node:crypto");
const fs = require("node:fs/promises");
const path = require("node:path");
const Discord = require("discord.js");
const Packet = require("./packets/Packet");

const SHOTS_DIR = "/gta/sa/mta/servers/scavengesurvive/scavengesurvive-mta/resources/[scavengesurvive]/staff/discordshots";
const TAKE_MS = 30000;
const NAMES_MS = 2000; // Discord drops an autocomplete answer after 3 s

const DEFINITION = {
    name: "screenshot",
    description: "Staff: take a picture of a player's screen (staff channel only)",
    options: [{ type: 3, name: "player", description: "An online player", required: true, autocomplete: true, max_length: 32 }],
};

class StaffScreenshot {
    // config: { staffRoles: [role names or ids], dir }
    constructor(bot, config, getSession) {
        this.bot = bot;
        this.staffRoles = config.staffRoles || [];
        this.dir = config.dir || SHOTS_DIR;
        this.getSession = getSession;
        this.pending = new Map(); // request id -> resolve
    }

    allowed(interaction) {
        const roles = interaction.member && interaction.member.roles && interaction.member.roles.cache;
        return interaction.channelId === this.bot.staffChannel
            && Boolean(roles && roles.some(r => this.staffRoles.includes(r.name) || this.staffRoles.includes(r.id)));
    }

    // one question to the game: its answer, or null when it is not connected or stays silent
    ask(type, payload, ms) {
        const session = this.getSession();
        if (!session || session.closed) return Promise.resolve(null);
        const id = crypto.randomBytes(8).toString("hex");
        return new Promise(resolve => {
            const timer = setTimeout(() => this.answer(id, null), ms);
            this.pending.set(id, value => {
                clearTimeout(timer);
                resolve(value && { ...value, id });
            });
            const packet = new Packet(type);
            packet.payload = { id, ...payload };
            session.send(packet);
        });
    }

    answer(id, value) {
        const resolve = this.pending.get(id);
        if (!resolve) return;
        this.pending.delete(id);
        resolve(value);
    }

    async onInteraction(interaction) {
        if (interaction.isAutocomplete()) {
            const answer = this.allowed(interaction)
                ? await this.ask("shot.players", { query: interaction.options.getFocused() || "" }, NAMES_MS)
                : null;
            // an empty Lua table arrives as an object or an array
            const names = answer && Array.isArray(answer.names) ? answer.names : [];
            await interaction.respond(names.slice(0, 25).map(name => ({ name: String(name), value: String(name) })));
            return;
        }
        if (!this.allowed(interaction)) {
            await interaction.reply({
                content: "This command is for staff, in the staff channel.",
                flags: Discord.MessageFlags.Ephemeral,
            });
            return;
        }
        await interaction.deferReply();
        const payload = {
            player: interaction.options.getString("player"),
            actor: interaction.user.username,
            actorId: interaction.user.id,
        };
        const result = await this.ask("shot.take", payload, TAKE_MS);
        if (!result) {
            await interaction.editReply("The game server did not answer.");
            return;
        }
        if (!result.ok) {
            await interaction.editReply({ content: String(result.error || "No picture."), allowedMentions: { parse: [] } });
            return;
        }
        const picture = await fs.readFile(path.join(this.dir, `${result.id}.jpg`));
        const at = Math.floor(Date.now() / 1000);
        await interaction.editReply({
            content: `**${Discord.escapeMarkdown(String(result.name))}** · <t:${at}:F>`,
            files: [new Discord.AttachmentBuilder(picture, { name: "screenshot.jpg" })],
            allowedMentions: { parse: [] },
        });
    }
}

StaffScreenshot.DEFINITION = DEFINITION;
module.exports = StaffScreenshot;
