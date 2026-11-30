import type {
    ExtensionAPI,
    ExtensionContext,
} from "@earendil-works/pi-coding-agent";

const POMMIT_ACTIVITY_CHARACTERS_MAX = 120;

function formatPommitActivityValue(value: unknown): string {
    const singleLine =
        typeof value === "string" ? value.replace(/\s+/gu, " ").trim() : "";
    if (!singleLine) return "...";
    if (singleLine.length <= POMMIT_ACTIVITY_CHARACTERS_MAX) return singleLine;
    return `${singleLine.slice(0, POMMIT_ACTIVITY_CHARACTERS_MAX - 3)}...`;
}

export function formatPommitToolActivity(
    toolName: string,
    args: Record<string, unknown>,
): string {
    if (toolName === "read")
        return `→ read ${formatPommitActivityValue(args.path)}`;
    if (toolName === "rogt")
        return `→ rogt ${formatPommitActivityValue(args.operation)}`;
    if (toolName === "grep")
        return `→ grep ${formatPommitActivityValue(args.pattern)}`;
    if (toolName === "find" || toolName === "ls")
        return `→ ${toolName} ${formatPommitActivityValue(args.path ?? args.pattern)}`;
    return `→ ${formatPommitActivityValue(toolName)}`;
}

export function buildPommitSystemPrompt(hint: string): string {
    return [
        "Inspect the staged diff and write a commit message describing only what's staged.",
        "When it helps, check recent commits for the affected file or directory to learn the local scope and wording. Use history for style, not as evidence of what changed.",
        "Return only the message. Prefer a concise imperative subject; add a body when it explains something the subject cannot. Omit commentary and sign-offs.",
        hint ? `Optional user hint: ${hint}` : "",
    ]
        .filter(Boolean)
        .join("\n");
}

function hasNoSessionFlag(argv: string[]): boolean {
    return argv.includes("--no-session");
}

async function git(
    pi: ExtensionAPI,
    cwd: string,
    args: string[],
    acceptedCodes: number[] = [0],
): Promise<string> {
    const result = await pi.exec("git", args, { cwd });
    if (!acceptedCodes.includes(result.code)) {
        throw new Error(
            result.stderr.trim() ||
                `git ${args[0]} failed with exit code ${result.code}`,
        );
    }
    return result.stdout;
}

function printAfterShutdown(message: string): void {
    process.once("exit", () => process.stderr.write(`pommit: ${message}\n`));
    process.exitCode = 1;
}

export default function pommit(pi: ExtensionAPI): void {
    pi.registerFlag("pommit", {
        description: "Generate a staged commit message in a headless session",
        type: "boolean",
        default: false,
    });
    pi.registerFlag("pommit-hint", {
        description: "Optional guidance for the generated commit message",
        type: "string",
    });

    let active = false;
    let writingMessageAnnounced = false;
    const fail = (ctx: ExtensionContext, error: unknown) => {
        printAfterShutdown(
            error instanceof Error ? error.message : String(error),
        );
        ctx.shutdown();
    };

    pi.on("before_agent_start", async (event) => {
        if (!active) return;
        const hint = String(pi.getFlag("pommit-hint") ?? "").trim();
        return {
            systemPrompt: `${event.systemPrompt}\n\n${buildPommitSystemPrompt(hint)}`,
        };
    });

    pi.on("tool_execution_start", async (event) => {
        if (!active) return;
        process.stderr.write(
            `pommit: ${formatPommitToolActivity(event.toolName, event.args)}\n`,
        );
    });

    pi.on("message_update", async (event) => {
        if (!active || writingMessageAnnounced) return;
        const updateType = event.assistantMessageEvent.type;
        if (updateType !== "text_start" && updateType !== "text_delta") return;
        writingMessageAnnounced = true;
        process.stderr.write("pommit: writing commit message…\n");
    });

    pi.on("session_start", async (_event, ctx) => {
        if (pi.getFlag("pommit") !== true) return;
        try {
            if (!hasNoSessionFlag(process.argv))
                throw new Error("--pommit requires --no-session");
            if (ctx.hasUI) throw new Error("--pommit requires --print");
            await git(pi, ctx.cwd, ["rev-parse", "--is-inside-work-tree"]);
            const staged = await pi.exec(
                "git",
                ["diff", "--cached", "--quiet"],
                {
                    cwd: ctx.cwd,
                },
            );
            if (staged.code === 0) throw new Error("No staged changes");
            if (staged.code !== 1) {
                throw new Error(
                    staged.stderr.trim() || "Could not inspect staged changes",
                );
            }

            pi.setActiveTools(["read", "grep", "find", "ls", "rogt"]);
            writingMessageAnnounced = false;
            active = true;
        } catch (error) {
            fail(ctx, error);
        }
    });
}
