# Attachments and images (tag: `assets`)

Added 2026-12-02 by the owner (issue 826). [AGENTS.md](../../AGENTS.md#attachments-and-images-tag-assets) keeps the summary of this
tag; read this file when a task downloads, loads or adds an attachment, especially an image.

1. **Where they are.** Attachments (screenshots and other images of this repository) are stored in the repository
   `https://github.com/ChenYilong/ChenYilong`, in the folder named like this repository plus `docs/assets`. For this
   repository: `CYLTabBarController/docs/assets/`
   (`https://github.com/ChenYilong/ChenYilong/tree/master/CYLTabBarController/docs/assets`).
2. **Local path first.** When you download or load an attachment, use the local path
   `../ChenYilong/CYLTabBarController/docs/assets/<file>` instead of
   `https://github.com/ChenYilong/ChenYilong/blob/master/CYLTabBarController/docs/assets/<file>`. By default assume that the
   repository `ChenYilong/ChenYilong` is already checked out in the folder next to this repository's folder (`..` is the
   parent of this repository's root folder).
3. **Not found locally.** Run `git pull` in `../ChenYilong`, then look for the file again.
4. **Still not found.** Only then load the network resource, for example
   `https://raw.githubusercontent.com/ChenYilong/ChenYilong/master/CYLTabBarController/docs/assets/<file>`. If `../ChenYilong`
   does not exist at all, say so in the reply and go straight to the network resource.
5. **Reads only.** This path is an exception to the `file-scope` tag for this one folder
   ([file-scope.md](file-scope.md), rule 9). Adding or changing files there, and linking them from documents, follows
   the `screenshots` tag ([screenshots.md](screenshots.md), [Screenshot-Guidelines.md](../Screenshot-Guidelines.md)):
   push to the `master` branch of the image repository under a new file name, never overwrite or delete a file there.
6. **Old paths.** A document that names `docs/assets/<name>.png` for a file that is not in this repository means
   `<name>.png` in the folder above.
