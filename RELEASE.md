# Release checklist

## v0.1.0

1. Create a standalone repository.

```bash
gh repo create vangie/proxyctl --public --description "A tiny shell proxy controller for env vars, tools, Git, and SSH" --source . --remote origin --push
```

If the repository already exists:

```bash
git remote add origin https://github.com/vangie/proxyctl.git
git push -u origin HEAD
```

2. Create and push the first release tag.

```bash
git tag v0.1.0
git push origin v0.1.0
```

3. Create a GitHub release.

```bash
gh release create v0.1.0 \
  --title "proxyctl v0.1.0" \
  --notes "Initial zsh / Oh My Zsh plugin release with env vars, tools, Git, SSH rules, NO_PROXY, test, doctor, and completion support."
```

4. Verify installation.

```bash
git clone https://github.com/vangie/proxyctl.git \
  ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/proxyctl
```

Then add `proxyctl` to `plugins=(...)` in `~/.zshrc` and run:

```bash
source ~/.zshrc
proxy status
proxy test
proxy doctor
```
