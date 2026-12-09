.pragma library

function values(value) {
    if (value === null || typeof value !== "object"
            || typeof value.length !== "number" || value.length < 0
            || Math.floor(value.length) !== value.length) {
        return null;
    }
    var result = [];
    for (var i = 0; i < value.length; ++i) {
        result.push(value[i]);
    }
    return result;
}
