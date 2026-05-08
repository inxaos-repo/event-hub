# syntax=docker/dockerfile:1.7
#
# event-hub Dockerfile — placeholder. Phase 1 implementation lands in PR #1.
#
# IMPORTANT — when implementing the runtime stage, do NOT install gss-ntlmssp.
# See mail-hub issue #23 for the full RCA. Use .NET 9's managed NTLM via
# AppContext.SetSwitch("System.Net.Security.UseManagedNtlm", true) as the
# very first executable statement in Program.cs.
# Required apt packages: libgssapi-krb5-2 ONLY.
#
# See also: mail-hub#23 https://github.com/inxaos-repo/mail-hub/issues/23

FROM mcr.microsoft.com/dotnet/runtime:9.0 AS placeholder
RUN echo "event-hub placeholder image — see Phase 1 PR for real implementation" > /app/STATUS
ENTRYPOINT ["cat", "/app/STATUS"]
