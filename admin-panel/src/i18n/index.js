import translations from './ru.json';

const getValue = (obj, path) => {
  return path.split('.').reduce((acc, part) => (acc && acc[part] !== undefined ? acc[part] : undefined), obj);
};

export const t = (key, fallback) => {
  const value = getValue(translations, key);
  if (typeof value === 'string') {
    return value;
  }
  return fallback !== undefined ? fallback : key;
};

export const format = (template, variables = {}) => {
  if (!template) return '';
  return template.replace(/\{(\w+)\}/g, (_, name) => (variables[name] !== undefined ? variables[name] : `{${name}}`));
};
