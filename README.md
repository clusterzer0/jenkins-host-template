# A Jenkins host in one small repository

Make your own copy, run a handful of `make` commands, and you have a Jenkins controller on
Docker whose whole configuration lives in your copy. It is built on
[`clusterzer0/jenkins-platform`](https://github.com/clusterzer0/jenkins-platform),
which supplies the Jenkins image setup, the agent that applies changes safely,
and the Terraform module. **None of that platform code is copied here**, so your
copy has nothing to merge from upstream.

> **Status.** `host/main.tf` pins platform release `v0.1.0`. The steps below were run end to end on
> Ubuntu from this public repository against that published release, and earlier on macOS (see "What
> has been checked"). The platform's own end-to-end test now passes on a hosted Linux runner on its `main`
> branch (`v0.1.0` predates the fixes that made it pass); its
> [status page](https://github.com/clusterzer0/jenkins-platform/blob/main/docs/STATUS.md) has the details.

## Use it

You need Docker, Terraform 1.5 or later, and `make`.

1. **Make your own repository from this one** (use it as a template, or fork it) and clone it.
2. `make secrets` creates the passwords in `host/secrets/` (git-ignored). It never overwrites one.
3. `make configure REPO=<your repository's https address>` tells Jenkins where its configuration lives:
   your copy of this repository. For a private repository, put a read-only token in
   `host/secrets/gitops_token`.
4. `make up` creates Jenkins. Terraform shows its plan and asks before it applies.
5. `make url` prints the address and where the admin password is.

From then on you change Jenkins by committing to your repository. The controller's agent pulls
the commit, asks the live controller whether it would accept it, applies it, and rolls back if
applying fails.

## The interface

The `make` targets are the interface of this repository, and they are a promise: **their names,
their arguments and what they mean stay the same for the life of the repository.** A new target
may be added. None is renamed, removed or given a different meaning. What they run underneath
(the Terraform in `host/`, the scripts) can change, and will. If you script against anything
here, script against these.

| Target | What it does |
|---|---|
| `make secrets` | Create the passwords. Never overwrites an existing one. |
| `make configure REPO=<url>` | Set the repository Jenkins pulls its configuration from. Safe to repeat. |
| `make plan` | Show what would change. Changes nothing. |
| `make up` | Create or update Jenkins. Terraform asks before it applies. |
| `make url` | Print the address and where the admin password is. |
| `make upgrade VERSION=<tag>` | Move to a platform release, then show the plan. |
| `make down CONFIRM=yes` | Remove Jenkins **and its home volume**, which holds your build history. |

`make help` lists them. Run them from the root of the repository. They run Terraform from `host/`
for you, which matters: Terraform keeps absolute paths in its state, so running it from another
directory makes it replace the containers.

## What lives where

| Path | What it is | You change it when |
|---|---|---|
| `host/` | The deployment: one module call, pinned to a platform release | you take a platform update, or change a port |
| `casc/` | The controller's configuration (users, security, settings) | you change how Jenkins is set up |
| `plugins.txt`, `plugins.lock.txt` | The plugins Jenkins installs: what you ask for, and the exact versions that resolves to. The controller will not start without the lock | you want a different plugin; then restart the controller |
| `jobs/` | One Job DSL file per job; a seed job creates and deletes jobs to match | you add or remove a job |
| `pipelines/` | The Jenkinsfiles those jobs run | you change what a job does |
| `host/secrets/` | Passwords. Git-ignored. Never committed | never by hand |

## How platform updates reach you

They don't, until you choose. `host/main.tf` names a release tag, and a tag does not move.
To take an update:

1. `make upgrade VERSION=<the new tag>` changes that one line, then shows the plan. A platform
   update that changes the images replaces the containers; the Jenkins home volume is kept.
2. Read the plan.
3. `make up`.

`renovate.json` lets [Renovate](https://docs.renovatebot.com/) open the same change as a pull
request for you. It has not been run against this repository yet.

The platform's release notes say when an update needs a change in `casc/`, such as a new
setting or a renamed secret. Read them before you merge.

## Changing plugins

The Jenkins image is the stock one; the plugins install from `plugins.lock.txt` when it starts, so
the first start needs internet access and takes a little longer. To change them, edit `plugins.txt`,
regenerate the lock with the platform's `scripts/lock-plugins.sh` (copy that one file; it takes the
directory holding your `plugins.txt`, and needs Docker and the network), for example
`JENKINS_VERSION=<the tag you run> lock-plugins.sh .`, commit both files, and restart the controller.
The lock must be resolved against the Jenkins tag you actually run. Take `lock-plugins.sh` from the
platform's `main`, not from the `v0.1.0` tag: that copy writes the right lock but, on Linux, leaves
root-owned files in its temp directory and exits non-zero. The agent logs `RESTART REQUIRED` when
it sees the list change. Land the plugin change in its own commit, before the configuration that
needs it: a commit that does both is rejected, because the plugin is not installed yet.

## Editing your configuration safely

The files in `casc/` work only against the platform's controller. Before you
restructure them, read the platform's notes on what they are coupled to
(`docs/USING-AS-A-MODULE.md` in the platform repository). The short version:

- Keep the three user ids `admin`, `gitops-bot` and `build-runner`. The agent
  logs in as `gitops-bot` and needs administrator rights.
- Keep `casc/00-core.yaml` under that name. The module waits for it.
- Keep at least one file in `jobs/`. The seed job fails with none.

Do not remove the `gitops-bot` account or its administrator permission. At the
time of writing the platform's check does not catch that: the commit applies,
and the agent is then locked out of the controller until you reload by hand.
A fix is in progress; the platform's release notes will say which release has it.

## Taking it down

`make down CONFIRM=yes` removes the containers **and the Jenkins home volume**, which holds your
build history. Without `CONFIRM=yes` it refuses and says why. Back the volume up first if you want
the history.

## What has been checked

On an Ubuntu 26.04 machine (x86_64), from this repository exactly as published (cloned anonymously,
no edits), with Terraform fetching the module from GitHub at `v0.1.0`: `make secrets`, `make configure`,
`make plan` and `make up` brought up a controller. It was the stock `jenkins/jenkins:2.580.2-lts` image
(no baked plugins); all 86 plugins in `plugins.lock.txt` were installed at start in 9 seconds. Anonymous
access was refused and `admin` signed in; the seed job created the example job from `jobs/`, and a build of
it succeeded. A good commit to the repository was applied by the agent, a bad one was rejected with the
controller unchanged, and the fix that followed was accepted; a new job file became a new job.
`make plan` then reported no changes, `make upgrade VERSION=v0.1.0` ran a real `terraform init -upgrade`
against GitHub and also reported no changes, `make down` without `CONFIRM=yes` refused, and with it
removed everything. Nothing was left behind, and the host's other containers, volumes, networks and images
were identical to a snapshot taken first. An earlier run of the same steps on macOS matched.

Caveats. "Your repository" in that run was a local git daemon, because a real copy of this template
would have meant creating another repository just for a test. `make upgrade` was only ever pointed at the
tag it already had, since there is no later release to move to. The Linux host's user was uid 1000, the same
as the controller's, so it could not show the secrets-folder permission problem that the platform's
hosted-runner CI found (and the platform has since fixed). That CI job, the platform's own end-to-end test,
passes on the platform's `main` now (`v0.1.0` predates the fix). This walkthrough has not itself been run
on a hosted runner.

## License

Apache-2.0. See [LICENSE](LICENSE).
