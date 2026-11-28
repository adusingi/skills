# Skills

Agent skills that I use every day. I share new ones from time to time.

Each skill is a folder with a `SKILL.md` file. They work in Claude Code and in other agents that read skills. Use them as they are, or change them to fit your work.

## Install

<details open>
<summary><strong>Claude Code</strong> (plugin, updates itself)</summary>

```bash
claude plugin marketplace add adusingi/skills
claude plugin install adusingi-skills@adusingi
```

</details>

<details>
<summary><strong>Any other agent, or editable files</strong></summary>

```bash
npx skills@latest add adusingi/skills
```

Run `npx skills@latest update` to update.

</details>

<details>
<summary><strong>One skill, by hand</strong></summary>

Copy the skill folder into `~/.claude/skills/` (or your agent's skills folder).

</details>

## Skills

### Web

| Skill | What it does |
| --- | --- |
| [`site-search`](./skills/web/site-search/SKILL.md) | Searches a website through its Cloudflare [Search for Agents](https://blog.cloudflare.com/search-for-agents) endpoint (`/.well-known/search`) instead of crawling pages. It also turns the endpoint on for your own Cloudflare domain. |

## License

[MIT](./LICENSE)
