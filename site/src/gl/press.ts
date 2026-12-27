import common from "./common.glsl?raw";
import artery from "./artery.glsl?raw";
import backdrop from "./backdrop.glsl?raw";
import cursor from "./cursor.glsl?raw";
import drop from "./drop.glsl?raw";
import splash from "./splash.glsl?raw";

const SOURCES = { artery, backdrop, cursor, drop, splash };
export type Plate = keyof typeof SOURCES;
export type Uniforms = Record<string, number | ArrayLike<number>>;

interface Program {
  handle: WebGLProgram;
  spots: Map<string, { at: WebGLUniformLocation; type: number }>;
}

const programs = new Map<Plate, Program>();
let gl: WebGL2RenderingContext | null | undefined;

function context() {
  if (gl !== undefined) return gl;
  gl = document.createElement("canvas").getContext("webgl2", { antialias: false, depth: false, powerPreference: "high-performance" });
  gl?.canvas.addEventListener("webglcontextlost", () => {
    gl = null;
    programs.clear();
  });
  return gl;
}

function compile(gl: WebGL2RenderingContext, plate: Plate): Program {
  const known = programs.get(plate);
  if (known) return known;
  const handle = gl.createProgram();
  const stages = [
    [gl.VERTEX_SHADER, "#version 300 es\nvoid main() { gl_Position = vec4(vec2(gl_VertexID & 1, gl_VertexID >> 1) * 4.0 - 1.0, 0, 1); }"],
    [gl.FRAGMENT_SHADER, common + SOURCES[plate]],
  ] as const;
  for (const [type, source] of stages) {
    const shader = gl.createShader(type)!;
    gl.shaderSource(shader, source);
    gl.compileShader(shader);
    gl.attachShader(handle, shader);
    gl.deleteShader(shader);
  }
  gl.linkProgram(handle);
  if (!gl.getProgramParameter(handle, gl.LINK_STATUS)) {
    const [, fragment] = gl.getAttachedShaders(handle) ?? [];
    throw new Error(`${plate}: ${fragment ? gl.getShaderInfoLog(fragment) : gl.getProgramInfoLog(handle)}`);
  }
  const spots: Program["spots"] = new Map();
  for (let i = 0; i < gl.getProgramParameter(handle, gl.ACTIVE_UNIFORMS); i++) {
    const { name, type } = gl.getActiveUniform(handle, i)!;
    spots.set(name.replace("[0]", ""), { at: gl.getUniformLocation(handle, name)!, type });
  }
  const program = { handle, spots };
  programs.set(plate, program);
  return program;
}

export const canPress = () => context() !== null;

/**
 * Draws a plate onto a 2D canvas. Every living thing of the page shares one WebGL context: browsers
 * allow few, and a program is compiled once however many canvases use it.
 */
export function press(target: HTMLCanvasElement, plate: Plate, uniforms: Uniforms, scale: number) {
  const gl = context();
  const { width, height } = target;
  if (!gl || !width || !height) return false;
  const room = gl.canvas;
  if (room.width < width) room.width = width;
  if (room.height < height) room.height = height;
  const { handle, spots } = compile(gl, plate);
  gl.viewport(0, 0, width, height);
  gl.useProgram(handle);
  const all: Uniforms = { u_time: 0, ...uniforms, u_size: [width / scale, height / scale], u_scale: scale };
  for (const [name, value] of Object.entries(all)) {
    const spot = spots.get(name);
    if (!spot) continue;
    const list = typeof value === "number" ? [value] : value;
    if (spot.type === gl.FLOAT) gl.uniform1fv(spot.at, list as Float32List);
    else if (spot.type === gl.FLOAT_VEC2) gl.uniform2fv(spot.at, list as Float32List);
    else if (spot.type === gl.FLOAT_VEC3) gl.uniform3fv(spot.at, list as Float32List);
    else gl.uniform4fv(spot.at, list as Float32List);
  }
  gl.disable(gl.BLEND);
  gl.drawArrays(gl.TRIANGLES, 0, 3);
  const paper = target.getContext("2d")!;
  paper.clearRect(0, 0, width, height);
  paper.drawImage(room as HTMLCanvasElement, 0, room.height - height, width, height, 0, 0, width, height);
  return true;
}
