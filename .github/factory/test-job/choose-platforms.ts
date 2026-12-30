import { readFileSync } from "node:fs";
import { allPlatforms, platformsFor } from "./platforms.js";

const chosen = platformsFor(readFileSync(0, "utf8").split("\n").filter(Boolean));
console.log(allPlatforms.map((platform) => `${platform}=${chosen.includes(platform)}`).join("\n"));
