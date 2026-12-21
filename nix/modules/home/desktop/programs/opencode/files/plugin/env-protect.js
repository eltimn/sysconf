import { Plugin } from "@opencode/plugin"

export default Plugin.define({
  id: "env-protect",
  async setup(ctx) {
    await ctx.tool.hook("execute.before", (event) => {
      if (event.tool === "read" && event.input?.filePath?.includes(".env")) {
        throw new Error("Do not read .env files")
      }
    })
  },
})
