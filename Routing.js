// Pulse indexes and PipeWire node ids are different namespaces.
function routes(nodes, inputs, sinks) {
    const names = new Map(sinks.map(s => [s.index, s.name]));
    const streams = new Map();
    for (const input of inputs) {
        const serial = input.properties?.["object.serial"];
        if (serial != null && Number.isInteger(input.index) && input.index >= 0)
            streams.set(String(serial), input);
    }
    const result = [];
    for (const node of nodes) {
        const serial = node?.properties?.["object.serial"];
        const input = serial == null ? null : streams.get(String(serial));
        if (input)
            result.push({ index: input.index, output: names.get(input.sink) });
    }
    return result;
}
