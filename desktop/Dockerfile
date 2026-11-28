# BEAST 2 virtual desktop for RenkuLab.
# Renku's VNC desktop image + the same pinned conda environment as the
# build-from-code launchers, so BEAUti, Tracer, FigTree and DensiTree open
# in the browser. Build context: the repository root.
#   docker build -f desktop/Dockerfile -t beast2-desktop .
FROM renku/renkulab-vnc:3.11-0.25.0

USER jovyan

# Pinned BEAST 2 toolchain in its own env (kept out of the Jupyter base env).
COPY --chown=jovyan:users environment.yml /tmp/beast2-environment.yml
RUN mamba env create -y -q -p /opt/conda/envs/beast2 -f /tmp/beast2-environment.yml \
 && mamba clean -y --all \
 && rm /tmp/beast2-environment.yml

# Helper scripts, examples and default package list from this repository.
USER root
RUN mkdir -p /opt/beast2-tools/icons && chown -R jovyan:users /opt/beast2-tools
USER jovyan
COPY --chown=jovyan:users scripts /opt/beast2-tools/scripts
COPY --chown=jovyan:users examples /opt/beast2-tools/examples
COPY --chown=jovyan:users beast-packages.txt /opt/beast2-tools/beast-packages.txt

# Desktop shortcuts (same pattern as the Git GUI shortcuts of the base image).
COPY --chown=jovyan:users desktop/applications/*.desktop /home/jovyan/Desktop/
RUN chmod +x /opt/beast2-tools/scripts/* /home/jovyan/Desktop/*.desktop \
 && for app in beauti beast densitree tracer figtree treeannotator logcombiner; do \
      icon="$(find /opt/conda/envs/beast2 -iname "${app}*.png" 2>/dev/null | sort | tail -1)"; \
      [ -n "$icon" ] && cp "$icon" "/opt/beast2-tools/icons/${app}.png" || true; \
    done

# BEAST tools after the base env on PATH, so Jupyter's Python is not shadowed.
# Packages installed with BEAUti (File > Manage Packages) or packagemanager land
# in persistent storage and survive session restarts.
ENV BEAST2_TOOLS=/opt/beast2-tools \
    BEAST2_PACKAGE_DIR=/home/jovyan/work/.beast/2.7 \
    JAVA_TOOL_OPTIONS="-Dbeast.user.package.dir=/home/jovyan/work/.beast/2.7" \
    PATH=/home/jovyan/.local/bin:/opt/conda/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/home/jovyan/.renku/bin:/opt/conda/envs/beast2/bin:/opt/beast2-tools/scripts

WORKDIR /home/jovyan/work
