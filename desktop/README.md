# Desktop shell

The current demo desktop is a local HTML/CSS preview in `index.html`. It provides a Windows-inspired desktop surface with a Start menu, File Manager, Settings, and About window.

The preview is intentionally self-contained and uses link navigation rather than relying on advanced JavaScript features that the temporary NetSurf runtime may not implement.

The desktop content is separate from the rendering engine. NetSurf is only a temporary framebuffer renderer; it is not the desktop shell's permanent runtime and is not part of privileged system services.

The production desktop will gain real app lifecycle, window/session management, system APIs, and a maintained final web runtime after the boot and service boundaries are established.