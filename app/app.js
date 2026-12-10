
const config = window.APP_CONFIG || {};

const allowedEnvironments = [
    "LOCAL",
    "DEV",
    "QA",
    "PROD"
];

const requestedEnvironment =
    String(config.environment || "LOCAL").toUpperCase();

const environment = allowedEnvironments.includes(
    requestedEnvironment
) ? requestedEnvironment : "LOCAL";

document.body.dataset.env = environment;

const fields = {
    "environment": environment,
    "environment-badge": environment,
    "version": config.version,
    "build-number": config.buildNumber,
    "commit": config.commit,
    "cloud-provider": config.cloudProvider,
    "region": config.region,
    "deployment-time": config.deploymentTime
};

Object.entries(fields).forEach(([id, value]) => {
    const element = document.getElementById(id);

    if (element) {
        element.textContent = value ?? "Not Available";
    }
});

document.querySelectorAll(".stage").forEach(stage => {
    if (stage.dataset.env === environment) {
        stage.classList.add("active");
    }
});

async function checkHealth() {
    const status = document.getElementById("health-status");
    const dot = document.getElementById("status-dot");

    try {
        const response = await fetch("/health", {
            cache: "no-store",
            signal: AbortSignal.timeout(5000)
        });

        if (!response.ok) {
            throw new Error("Health check failed");
        }

        const data = await response.json();

        if (data.status !== "healthy") {
            throw new Error("Unexpected health response");
        }

        status.textContent = "Application Operational";
        dot.className = "status-dot healthy";

    } catch (error) {
        status.textContent = "Health Check Unavailable";
        dot.className = "status-dot unhealthy";
    }
}

checkHealth();

setInterval(checkHealth, 30000);

