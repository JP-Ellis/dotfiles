import { execFile } from "node:child_process";
import { promisify } from "node:util";

const run = promisify(execFile);

export default {
  id: "dotfiles",
  async setup(ctx) {
    // Keep the caller's Git, mise and shell configuration in personal sessions.
    await ctx.shell.hook("create.before", ({ env }) => {
      if (!process.env.POPENCODE_CONFIG_HOME) return;
      env.XDG_CONFIG_HOME = process.env.POPENCODE_CONFIG_HOME;
      for (const key of ["XDG_DATA_HOME", "XDG_STATE_HOME", "XDG_CACHE_HOME"]) {
        const value = process.env[key];
        if (value?.endsWith("/opencode-personal")) {
          env[key] = value.slice(0, -"/opencode-personal".length);
        }
      }
      // Let `opencode` started from here load the default profile's skills.
      delete env.OPENCODE_DISABLE_CLAUDE_CODE;
      delete env.POPENCODE_CONFIG_HOME;
    });

    let warned = false;
    await ctx.tool.hook("execute.before", async ({ tool, agent, input }) => {
      if (tool !== "shell" || process.env.RTK_DISABLED === "1") return;
      try {
        const { stdout } = await run(
          "rtk",
          ["hook", "opencode", "--agent", agent, "--", input.command],
          // RTK checks project permissions relative to its working directory.
          { cwd: ctx.location.directory, timeout: 3000 },
        );
        const { command } = JSON.parse(stdout);
        if (command) input.command = command;
      } catch (error) {
        if (!warned) {
          console.warn(
            "RTK rewrite failed; using original command",
            error.code,
          );
          warned = true;
        }
      }
    });
  },
};
