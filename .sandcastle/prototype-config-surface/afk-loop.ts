// PROTOTYPE stand-in for the `afk-loop` package's exports.

export interface CommandResult {
  readonly exitCode: number;
  readonly output: string;
}
export type SandboxExec = (command: string, options?: { readonly cwd?: string; readonly timeoutMs?: number }) => Promise<CommandResult>;

export interface FailureFormat {
  readonly line: RegExp;
  readonly blockHeader: RegExp;
  readonly blockLine: RegExp;
}
export declare const xcodeFailures: FailureFormat;
export declare const gradleFailures: FailureFormat;
export declare const timedOutExitCode: number;

export interface Step {
  readonly name: string;
  readonly cwd: string;
  readonly command: string;
  readonly format: FailureFormat;
}

export interface Image {
  readonly source: string;
  readonly cpus?: number;
  readonly memoryMb?: number;
  readonly provision?: readonly string[];
}

interface Project {
  readonly name: string;
  readonly repo: string;
  readonly image: Image;
  readonly smokeIssue: number;
  readonly model?: string;
  readonly baseBranch?: string;
}

// ---- B and C: a platform is an object the project hands over ----

export interface Platform {
  readonly name: string;
  readonly folder: string;
  readonly standards: string;
  readonly presentWhen?: string;
  readonly agentBuildHint: string;
  readonly verified: string;
  steps(sandbox: SandboxExec): Promise<Step[]>;
  afterFailure?(sandbox: SandboxExec, exitCode: number): Promise<void>;
}

export interface LoopConfig extends Project {
  readonly platforms: readonly Platform[];
}
export declare function defineLoop(config: LoopConfig): LoopConfig;

// ---- A: values only, the loop owns both Test runs ----

export interface XcodeValues {
  readonly folder: string;
  readonly standards: string;
  readonly simulator: string;
  readonly packageParents: readonly string[];
  readonly app: { readonly workspace: string; readonly scheme: string };
}
export interface GradleValues {
  readonly folder: string;
  readonly standards: string;
  readonly tasks: readonly string[];
  readonly jvmArgs?: string;
}
export interface ValuesConfig extends Project {
  readonly xcode?: XcodeValues;
  readonly gradle?: GradleValues;
}
export declare function defineLoopFromValues(config: ValuesConfig): ValuesConfig;

// ---- C: A's values, turned into B's platforms by loop-shipped factories ----

export declare function xcodePlatform(values: XcodeValues): Platform;
export declare function gradlePlatform(values: GradleValues): Platform;
