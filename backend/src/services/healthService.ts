export type HealthStatus = {
  status: "ok";
  service: "ajedrez-inclusivo-api";
};

export function getHealthStatus(): HealthStatus {
  return {
    status: "ok",
    service: "ajedrez-inclusivo-api",
  };
}
