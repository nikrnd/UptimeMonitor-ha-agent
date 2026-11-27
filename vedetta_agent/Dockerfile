ARG BUILD_FROM
FROM $BUILD_FROM

# The agent binary is not baked into the image: run.sh downloads it from the
# Vedetta server at every start (checksum verified), so the add-on always runs
# the same agent version as the server.
COPY run.sh /run.sh
RUN chmod a+x /run.sh

# host_pid (needed to see the host processes) is incompatible with the s6-overlay
# init of the base image, which must be PID 1: the script is started directly.
ENTRYPOINT ["/run.sh"]
CMD []
