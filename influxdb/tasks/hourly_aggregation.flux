// InfluxDB 2 Task: Hourly aggregations (avg, max, min)
// Run: influx task create -f hourly_aggregation.flux
// Or create via InfluxDB UI: Load Data -> Tasks -> Create Task

option task = {
  name: "hourly-sensor-aggregation",
  every: 1h
}

from(bucket: "openhab")
  |> range(start: -1h)
  |> filter(fn: (r) => r._field == "value")
  |> filter(fn: (r) =>
    r._measurement == "temperature" or
    r._measurement == "humidity" or
    r._measurement == "pressure" or
    r._measurement == "power"
  )
  |> aggregateWindow(every: 1h, fn: mean, createEmpty: false)
  |> to(bucket: "openhab_hourly")
