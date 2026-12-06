var cur_molecule_mo_coeffs = [];

var show_nuclei = false;
const atom_colors = {
    0: "#FF1493",  // default (hot pink)
    1: "#FFFFFF",  // Hydrogen (White)
    2: "#D9FFFF",  // Helium (Cyan)
    3: "#CC80FF",  // Lithium (Purple)
    4: "#C2FF00",  // Beryllium (Green)
    5: "#FFB5B5",  // Boron (Pink)
    6: "#909090",  // Carbon (Dark Gray)
    7: "#3050F8",  // Nitrogen (Blue)
    8: "#FF0D0D",  // Oxygen (Red)
    9: "#90E050",  // Fluorine (Green)
    10: "#B3E3F5", // Neon (Cyan)
    11: "#AB5CF2", // Sodium (Purple)
    12: "#8AFF00", // Magnesium (Dark Green)
    13: "#BFA6A6", // Aluminum (Silver)
    14: "#F0C8A0", // Silicon (Clay/Beige)
    15: "#FF8000", // Phosphorus (Orange)
    16: "#FFFF30", // Sulfur (Yellow)
    17: "#1FF01F", // Chlorine (Green)
    18: "#80D1E3", // Argon (Cyan)
    19: "#8F40D4", // Potassium (Purple)
    20: "#3DFF00", // Calcium (Dark Green)
    26: "#E06633", // Iron (Orange-Brown)
    29: "#C88033", // Copper (Copper/Brown)
    30: "#7D80B0", // Zinc (Blue-Gray)
    35: "#A62929", // Bromine (Dark Red)
    53: "#940094"  // Iodine (Dark Purple)
  };

/*
the molecule template object will have the following fields
atoms: list of objects that look like {"elem": int, "coord": vec3}
box: the bounding box, [[-x, +x], [-y, +y], [-z, +z]]
mo_coeffs: list of list of floats, each are a list of what amplitudes to multiply which atomic orbital to get the molecular orbital
orbital_indices: list of list of 2 ints representing which index in mo_coeffs is which atomic orbital, first number is index of atom, second number is index of orbital of that atom
*/
async function import_setup(ob) {
    // first center the bounding box since all aframe a-box have (0, 0, 0) as the half the width/height/depth
    var shifts = [];
    var dims = [];
    for (var i=0; i<ob.box.length; i++) {
        // the range of this dimension
        var dim_range = ob.box[i];
        var size = dim_range[1] - dim_range[0];
        // center of space of the 'original' bounding box, if we shift by -ve of this to make center 0
        var old_center = (dim_range[0] + dim_range[1]) / 2;

        shifts.push(-old_center);
        dims.push(size);
    }

    // get the 3d diagonal of the bounding box
    var diag = Math.hypot(...dims);
    // we want to scale it down such that the diagonal i.e. length of the potential longest ray does not exceed 2.0
    // in the box's perspective coordinates (if you strech or shrinks it it changes the scale aframe param but the box's size to itself does not change)
    var scale_factor = 1.0 / diag;

    var new_box = {x: dims[0], y: dims[1], z: dims[2]};
    var box_scale = {x: scale_factor, y: scale_factor, z: scale_factor};

    // we are putting the molecule into this a-box
    const targ = document.getElementById('orbital-box');
    
    //set its a-box dimensions as well as the shader's uniform
    targ.setAttribute("width", new_box.x);
    targ.setAttribute("height", new_box.y);
    targ.setAttribute("depth", new_box.z);
    targ.setAttribute("material", {boxDim: new_box});
    targ.setAttribute("scale", box_scale);

    // for debug
    // const targ_d = document.getElementById('bounding-box');
    // targ_d.setAttribute("width", new_box.x);
    // targ_d.setAttribute("height", new_box.y);
    // targ_d.setAttribute("depth", new_box.z);
    // targ_d.setAttribute("scale", box_scale);

    // shift the atoms to this new 0 centered bounding box
    var atoms_new = [];
    for (var i=0; i<ob.atoms.length; i++) {
        var a = ob.atoms[i];
        var a1 = {elem: a.elem, coord: [a.coord[0] + shifts[0], a.coord[1] + shifts[1], a.coord[2] + shifts[2]]};
        atoms_new.push(a1);
    }

    // code injection for efficiency!
    // we essentially create new shader for each orbital
    for (var i=0; i<ob.mo_coeffs.length; i++) {
        // inject a shader for molecular orbital
        var mo_coeffs = ob.mo_coeffs[i];
        var mo_shader_name = `mo-${i}`;
        await register_shader_injection_specific(atoms_new, ob.orbital_indices, diag, mo_shader_name, mo_coeffs);

        // also one for raw atomic orbital
        var ao_coeffs = new Float32Array(ob.mo_coeffs.length);
        ao_coeffs[i] = 1.0;
        var ao_shader_name = `ao-${i}`;
        await register_shader_injection_specific(atoms_new, ob.orbital_indices, diag, ao_shader_name, ao_coeffs);
    }

    // also add the dots representing the nuclei
    const dots_container = targ.getElementsByClassName("nuclei-dots")[0];
    // remove all previous children of the nuclei-dots enitity
    removeAllChildren(dots_container);
    
    for (var i=0; i<atoms_new.length; i++) {
        var elem = atoms_new[i].elem;
        var coord = atoms_new[i].coord;

        var new_sphere = document.createElement('a-sphere');
        var elem_color = atom_colors[0];
        if (Object.hasOwn(atom_colors, elem)) {
            elem_color = atom_colors[elem];
        }
        new_sphere.setAttribute("color", elem_color);

        new_sphere.setAttribute("position", {x: coord[0], y: coord[1], z: coord[2]});
        new_sphere.setAttribute("radius", 0.1);

        dots_container.appendChild(new_sphere);
    }

    targ.setAttribute("material", {shader: "volumetric-new-mo-0"});
    // cache for later function call access
    cur_molecule_mo_coeffs = ob.mo_coeffs;

    create_choose_orbital_panel(ob.mo_coeffs.length);

    // adjust the inside VR panel
    document.getElementById("standalone-view").classList.add("display-none");
    document.getElementById("molecule-view").classList.remove("display-none");
}

function generate_select_mo_eventlistener(i) {
    return function () {
        const targ = document.getElementById('orbital-box');
        targ.setAttribute("material", {shader: `volumetric-new-mo-${i}`});
    };
}

function generate_select_ao_eventlistener(i, num_ao) {
    return function () {
        const targ = document.getElementById('orbital-box');
        targ.setAttribute("material", {shader: `volumetric-new-ao-${i}`});
    };
}

//generate the panel for choosing which mo to visualize
function create_choose_orbital_panel(num_mo) {
    var panel = document.getElementById('html-panel');
    var mo_container_div = panel.getElementsByClassName("mo-selection")[0];
    mo_container_div.replaceChildren();
    for (var i=0; i<num_mo; i++) {
        var btn = document.createElement('button');
        btn.innerHTML = i;
        btn.addEventListener('click', generate_select_mo_eventlistener(i));
        mo_container_div.appendChild(btn);
    }

    // for pure ao too
    var ao_container_div = panel.getElementsByClassName("ao-selection")[0];
    ao_container_div.replaceChildren();
    for (var i=0; i<num_mo; i++) {
        var btn = document.createElement('button');
        btn.innerHTML = i;
        btn.addEventListener('click', generate_select_ao_eventlistener(i, num_mo));
        ao_container_div.appendChild(btn);
    }
}

// set the AO to MO coefficients to visualize by setting the shader box's shader's uniforms
function set_box_mo_coeffs(coeffs) {
    const targ = document.getElementById('orbital-box');
    var mo_schema = {};
    for (var i=0; i<coeffs.length; i++) {
        mo_schema[`mo_coeff_${i}`] = coeffs[i];
    }
    targ.setAttribute("material", mo_schema);
}

function select_orbitals_basic(event) {
    var targ = event.target;
    // trace back to parent until we are at the button element
    // (not the elems for latex rendering inside)
    while (!targ.classList.contains("select-orbitals")) {
        targ = targ.parentElement;
    }
    // then we can select the attribute
    var orb = targ.getAttribute("orbital");

    // the orbital cloud is put into this a-box
    const box = document.getElementById('orbital-box');
    box.setAttribute("material", {shader: "volumetric", orbitalChoice: orb, boxDim: {x: 5, y: 5, z: 5}});
    box.setAttribute("width", 5);
    box.setAttribute("height", 5);
    box.setAttribute("depth", 5);
    box.setAttribute("scale", {x: 0.08, y: 0.08, z: 0.08});

    // if selected from page html buttons, also set the in VR panel
    document.getElementById("standalone-view").classList.remove("display-none");
    document.getElementById("molecule-view").classList.add("display-none");
}

// for when manual rotation by using html <input type="range"> elements
function rotation_slider_input() {
    var rl = document.getElementById("slider-roll").value;
    var pt = document.getElementById("slider-pitch").value;
    var yw = document.getElementById("slider-yaw").value;

    const targ = document.getElementById('orbital-box');
    targ.setAttribute("rotation", {x: rl, y: pt, z: yw});
}

// toggle for show/not show nuclei dots
function show_nuclei_input(event) {
    show_nuclei = event.target.checked;
    const orb_box = document.getElementById('orbital-box');
    const dots_container = orb_box.getElementsByClassName("nuclei-dots")[0];
    dots_container.setAttribute('visible', show_nuclei);
    orb_box.setAttribute("material", {"reducedOpacityForNucDots": show_nuclei?1:0});
    // if (show_nuclei === false) {} else {}
}

// activate advanced mode for way more orbitals
async function activate_advanced() {
    const orb_box = document.getElementById('orbital-box');
    orb_box.setAttribute("material", {"densityThreshold": 0.0001});

    await load_advanced_stock_molecules();

    load_stock_setup_set(stock_setup_list_advanced);
    document.getElementById("activated-hint").innerHTML = "Advanced mode activated";
}

// for importing custom molecule preset to render, under advanced settings tab
async function import_custom_molecule() {
    try {
        const custom_mol = JSON.parse(document.getElementById('import-custom-field').value);
        await import_setup(custom_mol);
        document.getElementById("imported-custom-hint").innerHTML = `Loaded custom molecule with ${custom_mol.atoms.length} atoms and ${custom_mol.mo_coeffs.length} base orbitals.`;
    } catch (error) {
        document.getElementById("imported-custom-hint").innerHTML = `Failed to load custom molecule, is the formatting wrong?`;
    }
}

// when the render parameters sliders are moved
function density_threshold_slider_input() {
    var v = parseFloat(document.getElementById("slider-density-threshold").value);
    var dens_threshold = Math.pow(10.0, v);
    const orb_box = document.getElementById('orbital-box');
    orb_box.setAttribute("material", {"densityThreshold": dens_threshold});
}

function density_scale_factor_slider_input() {
    var v = parseFloat(document.getElementById("slider-density-scale-factor").value);
    var dens_scale_factor = Math.pow(10.0, v);
    const orb_box = document.getElementById('orbital-box');
    orb_box.setAttribute("material", {"densityScaleFactor": dens_scale_factor});
}

function ijs_setup() {
    // select orbital buttons of basic mode
    var select_orbs = document.getElementsByClassName('select-orbitals');
    for (var i=0; i<select_orbs.length; i++) {
        select_orbs[i].addEventListener('click', select_orbitals_basic);
    }

    document.getElementById("show-nuclei-checkbox").addEventListener("input", show_nuclei_input);
    document.getElementById("show-nuclei-checkbox").checked = true;
    document.getElementById("slider-density-threshold").addEventListener("input", density_threshold_slider_input);
    document.getElementById("slider-density-scale-factor").addEventListener("input", density_scale_factor_slider_input);

    // document.getElementById("show-nuclei-checkbox-label").addEventListener("click", (e) => {e.preventDefault();});

    document.getElementById("slider-roll").addEventListener("input", rotation_slider_input);
    document.getElementById("slider-pitch").addEventListener("input", rotation_slider_input);
    document.getElementById("slider-yaw").addEventListener("input", rotation_slider_input);

    document.getElementById("advanced-mode").addEventListener("click", activate_advanced);

    document.getElementById("import-custom").addEventListener("click", import_custom_molecule);
}

document.addEventListener("DOMContentLoaded", ijs_setup);