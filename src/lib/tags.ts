// Descriptions for each tag, shown on /tags/ and on each /tags/{tag}/ page.
// Ported from the old Eleventy site's content/tags.njk. Values may contain
// inline HTML (links); tags without an entry fall back to "Posts about {tag}."
const TAG_DESCRIPTIONS: Record<string, string> = {
	ai: "Posts about AI, LLMs, AI-assisted coding, etc.",
	cicd: "Posts about CI/CD, pipelines, and build tools.",
	dev: "Posts about software development.",
	gamedev: "Posts about amateur game development.",
	github: "Posts about GitHub.",
	azure: "Posts about Azure DevOps.",
	musings: "Posts that are more philosophical than practical; your mileage may vary.",
	powershell: "Posts about PowerShell.",
	bash: "Posts about Bash.",
	cdk: "Posts about AWS CDK.",
	typescript: "Posts about TypeScript.",
	js13k: 'Posts about the <a href="https://js13kgames.com/">js13kgames</a> competition.',
	rushjs:
		'Posts about working with <a href="https://rushjs.io/">Rush</a> monorepos or <a href="https://rushstack.io/">Rush Stack</a> build tooling.',
	monorepo: "Posts about maintaining, and collaborating in, large-scale monorepos.",
	darksouls: "Posts about Dark Souls and other games in the Soulslike genre.",
	terraform: "Posts about Terraform.",
	videogames: "Posts about video games.",
	random: "Posts that don't fit anywhere else.",
    distributedsystems: "Posts about distributed systems, concurrency, and related challenges."
};

/** Tag description as HTML (may contain links). */
export function tagDescriptionHtml(tag: string): string {
	return TAG_DESCRIPTIONS[tag] ?? `Posts about ${tag}.`;
}

/** Tag description as plain text, e.g. for <meta name="description">. */
export function tagDescriptionText(tag: string): string {
	return tagDescriptionHtml(tag).replace(/<[^>]+>/g, "");
}
