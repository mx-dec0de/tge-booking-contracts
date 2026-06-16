function required(name) {
  const value = process.env[name];
  if (!value || value.trim() === "") {
    throw new Error(`Missing required env var: ${name}`);
  }
  return value;
}

function csv(name) {
  return required(name).split(",").map((value) => value.trim());
}

module.exports = { required, csv };

