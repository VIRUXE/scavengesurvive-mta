"use strict";

const Handler = require("./Handler");

// The game's answers to /screenshot, handed to the bot's StaffScreenshot (library/StaffScreenshot.js).
class ScreenshotHandler extends Handler {
    constructor() {
        super();
        this.types.add("shot.result");
        this.types.add("shot.names");
    }

    execute(bot, session, type, payload) {
        if (bot.staffScreenshot)
            bot.staffScreenshot.answer(payload.id, payload);
    }
}

module.exports = ScreenshotHandler;
